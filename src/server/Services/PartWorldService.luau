--!strict
-- PartWorldService (BUILD_QUEUE_V2 V2-3): stripped parts as real objects you can pick up, carry and drop.
-- Off unless Flags.physicalParts (and it needs Flags.partRarity, which makes the rolls).
-- Design: docs/DESIGN/PHYSICAL_PARTS_TECH.md.
--
-- The `records` table is the truth; a part model is only its view. Every change of state happens here without
-- yielding, so one record can never be picked up, dropped or removed twice.
-- V2-4: a part can be loaded into the truck bed (slots) and sold at the Parts Sell Pad; the server adds up the
-- price. With the flag on, wrecks pay in parts instead of common materials (SalvageService).
-- DO NOT switch the flag on for players before V2-5: there is no stash yet, so a leaving player's parts are lost.
-- NOT built yet: throwing, trailer slots, stash and saving.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CargoLook = require(game.ReplicatedStorage.Shared.Config.CargoLook)
local PartCatalog = require(game.ReplicatedStorage.Shared.Config.PartCatalog)
local PartRoutes = require(game.ReplicatedStorage.Shared.Config.PartRoutes)
local Vehicles = require(game.ReplicatedStorage.Shared.Config.Vehicles)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local BundleService = require(script.Parent.BundleService)
local CargoService = require(script.Parent.CargoService)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PartRollService = require(script.Parent.PartRollService)
local ProgressionService = require(script.Parent.ProgressionService)
local VehicleService = require(script.Parent.VehicleService)

local PartWorldService = {}

local PER_PLAYER = 12 -- loose or carried (parts in a truck bed have their own slot cap)
local PER_SERVER = 150
local DESPAWN_SECONDS = 300
local PICKUP_RANGE = 10
local LEASH = 25 -- a carried part further than this from its carrier is let go
local FOOT_MAX_WEIGHT = 40
local IDLE_SECONDS = 3
local MAX_SLOW = 0.5
local SLOW_PER_WEIGHT = 0.012
local PART_GROUP, CHARACTER_GROUP = "LooseParts", "Characters"
local LOAD_RANGE = 14 -- player and part must both be this close to the truck chassis
local LARGE_WEIGHT = 30 -- this heavy or heavier takes two bed slots
local BED_SLOTS: { [string]: number } = { pickup = 6, flatbed = 14, crawler = 4, tow = 2 }
local PAD_CENTER = Vector3.new(27, 0, 29) -- open ground south of GarageRoad; also listed in World/MapAudit
local PAD_HALF = 7
local PAD_TRUCK_RANGE = 16
local PAD_PLAYER_RANGE = 22 -- the prompt is on a corner post, so this reaches past the pad
local CONFIRM_SECONDS = 6
local RARE = 3 -- a sale holding this rarity or better needs a second press

local CATEGORY_SIZE: { [string]: Vector3 } = {
	Body = Vector3.new(3, 0.5, 2.4),
	Engine = Vector3.new(2.2, 1.8, 2),
	Wheel = Vector3.new(2.2, 1, 2.2),
	Glass = Vector3.new(2.6, 0.2, 1.8),
	Interior = Vector3.new(2, 1.6, 1.6),
	Scrap = Vector3.new(1.6, 1, 1.6),
}
local CONDITION_COLOR = {
	Color3.fromRGB(130, 82, 55),
	Color3.fromRGB(128, 122, 112),
	Color3.fromRGB(150, 158, 170),
	Color3.fromRGB(205, 215, 230),
}
local RARITY_COLOR = {
	Color3.fromRGB(230, 232, 236),
	Color3.fromRGB(110, 210, 120),
	Color3.fromRGB(90, 160, 250),
	Color3.fromRGB(190, 120, 240),
	Color3.fromRGB(245, 195, 60),
}

type Record = {
	uid: number,
	owner: Player,
	defId: string,
	rarity: number,
	condition: number,
	part: Part,
	prompt: ProximityPrompt,
	loadPrompt: ProximityPrompt,
	sell: number, -- fixed when the part is made, bonuses included
	state: "loose" | "carried" | "bed",
	truck: Model?,
	slots: { number },
	expiresAt: number,
	stillFor: number,
}

local records: { [number]: Record } = {}
local carrying: { [Player]: Record } = {}
local nextUid = 0
local folder: Folder
local pad: Model? = nil
local confirming: { [Player]: { key: string, at: number } } = {}

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function setMovement(player: Player, weight: number?)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if weight then
		humanoid:SetAttribute("PartBaseSpeed", humanoid.WalkSpeed)
		humanoid.WalkSpeed *= 1 - math.min(MAX_SLOW, weight * SLOW_PER_WEIGHT)
	else
		local base = humanoid:GetAttribute("PartBaseSpeed")
		if typeof(base) == "number" then
			humanoid.WalkSpeed = base
			humanoid:SetAttribute("PartBaseSpeed", nil)
		end
	end
end

local function publishBed(owner: Player, truck: Model)
	local total = 0
	for _, record in records do
		if record.state == "bed" and record.truck == truck then
			total += PartCatalog.byId[record.defId].weight
		end
	end
	truck:SetAttribute("PartWeight", total)
	local vehicle = VehicleService.get(owner)
	if vehicle and vehicle.model == truck then
		CargoService.refresh(vehicle)
	end
end

-- Takes a part out of a truck bed. The caller decides what happens to it next.
local function leaveBed(record: Record)
	local truck = record.truck
	record.truck = nil
	record.slots = {}
	record.state = "loose"
	local weld = record.part:FindFirstChild("BedWeld")
	if weld then
		weld:Destroy()
	end
	record.prompt.ActionText = "Pick up"
	record.prompt.MaxActivationDistance = 8
	record.loadPrompt.Enabled = true
	if truck and truck.Parent then
		publishBed(record.owner, truck)
	end
end

-- The truck is going away (despawn, respawn): the part is loose again where it is. It has to be solid again
-- at once, or it falls through the ground and is cleaned up as lost.
local function release(record: Record)
	leaveBed(record)
	record.expiresAt = os.clock() + DESPAWN_SECONDS
	record.stillFor = 0
	record.part.CanCollide = true
	record.part.Massless = false
	record.part.AssemblyLinearVelocity = Vector3.zero
end

local watchedTrucks: { [Model]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function watchTruck(truck: Model)
	if watchedTrucks[truck] then
		return
	end
	watchedTrucks[truck] = true
	truck.Destroying:Connect(function()
		for _, record in records do
			if record.state == "bed" and record.truck == truck then
				release(record)
			end
		end
	end)
end

local function remove(record: Record)
	if records[record.uid] ~= record then
		return
	end
	if record.state == "bed" then
		leaveBed(record)
	end
	records[record.uid] = nil
	if carrying[record.owner] == record then
		carrying[record.owner] = nil
		record.owner:SetAttribute("CarryingPart", nil)
		setMovement(record.owner, nil)
	end
	record.part:Destroy()
end

-- Parts lying around or in hand, for one player or (nil) the whole server. Bed parts do not count.
local function looseCount(player: Player?): number
	local n = 0
	for _, record in records do
		if record.state ~= "bed" and (player == nil or record.owner == player) then
			n += 1
		end
	end
	return n
end

-- True when stripping should pay in parts.
function PartWorldService.active(): boolean
	return folder ~= nil and Flags.enabled("physicalParts") and Flags.enabled("partRarity")
end

-- Parts are the pay, so one is never recycled to make room: the strip is refused instead.
function PartWorldService.hasRoom(player: Player, n: number): boolean
	return looseCount(player) + n <= PER_PLAYER and looseCount(nil) + n <= PER_SERVER
end

function PartWorldService.drop(player: Player): boolean
	local record = carrying[player]
	if not record then
		return false
	end
	carrying[player] = nil
	player:SetAttribute("CarryingPart", nil)
	setMovement(player, nil)
	record.state = "loose"
	record.stillFor = 0
	record.expiresAt = os.clock() + DESPAWN_SECONDS
	local part = record.part
	local weld = part:FindFirstChild("CarryWeld")
	if weld then
		weld:Destroy()
	end
	local root = rootOf(player)
	if root then
		part.CFrame = root.CFrame * CFrame.new(0, -1, -3.5)
	end
	part.CanCollide = true
	part.Massless = false
	part.Anchored = false
	part.AssemblyLinearVelocity = Vector3.zero
	if part:IsDescendantOf(Workspace) then
		pcall(function()
			part:SetNetworkOwner(nil)
		end)
	end
	record.prompt.ActionText = "Pick up"
	return true
end

function PartWorldService.pickUp(player: Player, uid: number): boolean
	local record = records[uid]
	if not record or record.state == "carried" then
		return false
	end
	if record.owner ~= player then
		NotifyService.send(player, "That's not your part.")
		return false
	end
	if carrying[player] or BundleService.carried(player) then
		NotifyService.send(player, "Your hands are full.")
		return false
	end
	local root = rootOf(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if
		not root
		or not humanoid
		or humanoid.Health <= 0
		or humanoid.SeatPart
		or (root.Position - record.part.Position).Magnitude > PICKUP_RANGE
	then
		return false
	end
	local def = PartCatalog.byId[record.defId]
	if def.weight > math.min(FOOT_MAX_WEIGHT, CargoService.carryLimit(player)) then
		NotifyService.send(player, "Too heavy to carry by hand.")
		return false
	end
	if record.state == "bed" then
		leaveBed(record)
	end
	local part = record.part
	record.state = "carried"
	carrying[player] = record
	player:SetAttribute("CarryingPart", record.uid)
	part.Anchored = false
	part.CanCollide = false
	part.Massless = true
	part.CFrame = root.CFrame * CFrame.new(0, -0.3, -2.4)
	local weld = Instance.new("WeldConstraint")
	weld.Name = "CarryWeld"
	weld.Part0 = root
	weld.Part1 = part
	weld.Parent = part
	record.prompt.ActionText = "Drop" -- same key as pick up, like the bundle crates
	setMovement(player, def.weight)
	return true
end

local function slotPosition(kind: string, slot: number): Vector3
	local bedZ = if kind == "flatbed" then 2.25 else 3
	local index = slot - 1
	local layer, within = index // 6, index % 6
	local x = if within % 2 == 0 then -1.5 else 1.5
	local z = bedZ + (within // 2 - 1) * 1.9
	return Vector3.new(x, CargoLook.SURFACE_Y + layer * 1.9, z)
end

-- One free slot, or a free left and right pair for a large part. Nil when the bed has no room.
local function freeSlots(truck: Model, total: number, large: boolean): { number }?
	local used: { [number]: boolean } = {}
	for _, record in records do
		if record.state == "bed" and record.truck == truck then
			for _, slot in record.slots do
				used[slot] = true
			end
		end
	end
	if large then
		for slot = 1, total - 1, 2 do
			if not used[slot] and not used[slot + 1] then
				return { slot, slot + 1 }
			end
		end
	else
		for slot = 1, total do
			if not used[slot] then
				return { slot }
			end
		end
	end
	return nil
end

function PartWorldService.load(player: Player, uid: number): boolean
	local record = records[uid]
	if not record or record.state == "bed" then
		return false
	end
	if record.owner ~= player then
		NotifyService.send(player, "That's not your part.")
		return false
	end
	local vehicle = VehicleService.get(player)
	local chassis = vehicle and vehicle.model.PrimaryPart
	if not vehicle or not chassis then
		NotifyService.send(player, "You have no pickup.")
		return false
	end
	local root = rootOf(player)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return false
	end
	if
		(root.Position - chassis.Position).Magnitude > LOAD_RANGE
		or (record.part.Position - chassis.Position).Magnitude > LOAD_RANGE
	then
		NotifyService.send(player, "Bring it closer to your truck.")
		return false
	end
	local def = PartCatalog.byId[record.defId]
	local kind = Vehicles[vehicle.vehicleId].bodyKind
	local large = def.weight >= LARGE_WEIGHT
	local slots = freeSlots(vehicle.model, BED_SLOTS[kind] or BED_SLOTS.pickup, large)
	if not slots then
		NotifyService.send(player, "No free bed slot.")
		return false
	end
	if CargoService.weight(vehicle) + def.weight > CargoService.capacity(vehicle) then
		NotifyService.send(player, "Your truck is full.")
		return false
	end
	if record.state == "carried" then
		PartWorldService.drop(player)
	end
	local part = record.part
	watchTruck(vehicle.model)
	record.state = "bed"
	record.truck = vehicle.model
	record.slots = slots
	part.Anchored = false
	part.CanCollide = false
	part.Massless = true
	local offset = slotPosition(kind, slots[1])
	if large then
		offset = Vector3.new(0, offset.Y, offset.Z)
	end
	part.CFrame = chassis.CFrame * CFrame.new(offset + Vector3.new(0, part.Size.Y / 2, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Name = "BedWeld"
	weld.Part0 = chassis
	weld.Part1 = part
	weld.Parent = part
	record.prompt.ActionText = "Take out"
	record.prompt.MaxActivationDistance = 6
	record.loadPrompt.Enabled = false
	publishBed(player, vehicle.model)
	ObjectiveService.report(player, "haul")
	return true
end

local function onPad(position: Vector3): boolean
	local d = position - PAD_CENTER
	return math.abs(d.X) <= PAD_HALF and math.abs(d.Z) <= PAD_HALF and math.abs(d.Y) <= 10
end

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- The player's parts lying on the pad, plus everything in the bed of their truck if it is parked beside it.
local function forSale(player: Player): { Record }
	local vehicle = VehicleService.get(player)
	local chassis = vehicle and vehicle.model.PrimaryPart
	local truckHere = chassis ~= nil
		and flatDistance(chassis.Position, PAD_CENTER) <= PAD_TRUCK_RANGE
	local out: { Record } = {}
	for _, record in records do
		if record.owner == player then
			if record.state == "bed" then
				if truckHere and vehicle and record.truck == vehicle.model then
					table.insert(out, record)
				end
			elseif onPad(record.part.Position) then
				table.insert(out, record)
			end
		end
	end
	table.sort(out, function(a, b)
		return a.uid < b.uid
	end)
	return out
end

-- Returns the money paid (0 when nothing was sold).
function PartWorldService.sell(player: Player): number
	local data = DataService.get(player)
	local root = rootOf(player)
	if not data or not root or not Flags.enabled("physicalParts") then
		return 0
	end
	if flatDistance(root.Position, PAD_CENTER) > PAD_PLAYER_RANGE then
		return 0
	end
	local list = forSale(player)
	if #list == 0 then
		NotifyService.send(player, "Put parts on the pad, or park your loaded truck beside it.")
		return 0
	end
	local total, rare = 0, 0
	local ids = {}
	for _, record in list do
		total += record.sell
		if record.rarity >= RARE then
			rare += 1
		end
		table.insert(ids, tostring(record.uid))
	end
	if rare > 0 then
		local key = table.concat(ids, ",")
		local asked = confirming[player]
		if not asked or asked.key ~= key or os.clock() - asked.at > CONFIRM_SECONDS then
			confirming[player] = { key = key, at = os.clock() }
			NotifyService.send(
				player,
				string.format(
					"%d Rare or better in this sale ($%d). Press again to sell.",
					rare,
					total
				)
			)
			return 0
		end
	end
	confirming[player] = nil
	-- Remove first, pay second, with no yield between: a part cannot be sold twice.
	for _, record in list do
		remove(record)
	end
	Ledger.source(player, "partsale", total)
	Ledger.funnel(player, 3)
	data.stats.totalEarned += total
	DataService.markDirty(player)
	ObjectiveService.report(player, "sell")
	ProgressionService.check(player)
	NotifyService.send(player, string.format("Sold %d parts for $%d", #list, total))
	return total
end

local function buildPad(): Model
	local model = Instance.new("Model")
	model.Name = "SellPad"
	local function block(name: string, size: Vector3, position: Vector3, color: Color3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position
		part.Color = color
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.Parent = model
		return part
	end
	local floor = block(
		"Floor",
		Vector3.new(PAD_HALF * 2, 0.2, PAD_HALF * 2),
		PAD_CENTER + Vector3.new(0, 0.25, 0),
		Color3.fromRGB(90, 200, 120)
	)
	floor.Material = Enum.Material.Neon
	floor.Transparency = 0.5
	local post = block(
		"Post",
		Vector3.new(0.8, 4, 0.8),
		PAD_CENTER + Vector3.new(PAD_HALF, 2, -PAD_HALF),
		Color3.fromRGB(60, 60, 66)
	)
	local sign = Instance.new("BillboardGui")
	sign.Size = UDim2.fromOffset(160, 26)
	sign.StudsOffset = Vector3.new(0, 3, 0)
	sign.MaxDistance = 80
	sign.Parent = post
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = Color3.fromRGB(170, 255, 190)
	text.TextStrokeTransparency = 0.3
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.Text = "Parts Sell Pad"
	text.Parent = sign
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell parts"
	prompt.ObjectText = "Sell Pad"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = post
	RateLimit.connectPrompt(prompt, "PartWorld.sell", function(who: Player)
		PartWorldService.sell(who)
	end)
	model.Parent = Workspace
	return model
end

local function build(
	owner: Player,
	roll: PartRollService.Roll,
	position: Vector3,
	bonus: number
): Record?
	local def = PartCatalog.byId[roll.defId]
	local row = PartRoutes.row(roll.defId, roll.rarity, roll.condition)
	if not def or not row then
		return nil
	end
	row.sell = math.floor(row.sell * bonus + 0.5)
	nextUid += 1
	local uid = nextUid
	local part = Instance.new("Part")
	part.Name = "LoosePart"
	part.Size = CATEGORY_SIZE[def.category] or CATEGORY_SIZE.Scrap
	part.Color = CONDITION_COLOR[roll.condition]
	part.Material = if roll.condition == 1
		then Enum.Material.CorrodedMetal
		elseif def.category == "Glass" then Enum.Material.Glass
		else Enum.Material.Metal
	part.CollisionGroup = PART_GROUP
	part.CanQuery = false
	part.CanTouch = false
	part.Position = position
	part:SetAttribute("PartUid", uid)
	part:SetAttribute("Weight", def.weight)
	part:SetAttribute("PartOwner", owner.UserId)

	if roll.rarity >= 3 then
		local glow = Instance.new("PointLight")
		glow.Color = RARITY_COLOR[roll.rarity]
		glow.Range = 4 + roll.rarity * 2
		glow.Brightness = 2
		glow.Parent = part
	end
	local plate = Instance.new("BillboardGui")
	plate.Name = "Nameplate"
	plate.Size = UDim2.fromOffset(220, 22)
	plate.StudsOffset = Vector3.new(0, 1.8, 0)
	plate.MaxDistance = 24
	plate.Parent = part
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextColor3 = RARITY_COLOR[roll.rarity]
	text.TextStrokeTransparency = 0.3
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.Text = PartRoutes.nameplate(row)
	text.Parent = plate

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PartPrompt"
	prompt.ActionText = "Pick up"
	prompt.ObjectText = def.name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = part

	local loadPrompt = Instance.new("ProximityPrompt")
	loadPrompt.Name = "PartLoadPrompt"
	loadPrompt.ActionText = "Load into pickup"
	loadPrompt.ObjectText = def.name
	loadPrompt.KeyboardKeyCode = Enum.KeyCode.F
	loadPrompt.HoldDuration = 0.4
	loadPrompt.MaxActivationDistance = 8
	loadPrompt.RequiresLineOfSight = false
	loadPrompt.UIOffset = Vector2.new(0, 70)
	loadPrompt.Parent = part

	local record: Record = {
		uid = uid,
		owner = owner,
		defId = roll.defId,
		rarity = roll.rarity,
		condition = roll.condition,
		part = part,
		prompt = prompt,
		loadPrompt = loadPrompt,
		sell = row.sell,
		state = "loose",
		truck = nil,
		slots = {},
		expiresAt = os.clock() + DESPAWN_SECONDS,
		stillFor = 0,
	}
	records[uid] = record
	RateLimit.connectPrompt(prompt, "PartWorld.part", function(who: Player)
		if records[uid] ~= record then
			return
		end
		if record.state == "carried" and record.owner == who then
			PartWorldService.drop(who)
		else
			PartWorldService.pickUp(who, uid)
		end
	end)
	RateLimit.connectPrompt(loadPrompt, "PartWorld.load", function(who: Player)
		if records[uid] == record then
			PartWorldService.load(who, uid)
		end
	end)
	part.Parent = folder
	part:SetNetworkOwner(nil)
	return record
end

-- Pops the rolled parts out around the wreck. Returns how many appeared.
-- The caller checks hasRoom first, in the same frame.
function PartWorldService.spawnFor(
	player: Player,
	rolls: { PartRollService.Roll },
	center: Vector3,
	bonus: number
): number
	if not PartWorldService.active() then
		return 0
	end
	local spawned = 0
	for i, roll in rolls do
		local angle = i / #rolls * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local record = build(player, roll, center + out * 4 + Vector3.new(0, 3, 0), bonus)
		if record then
			record.part.AssemblyLinearVelocity = out * 4 + Vector3.new(0, 12, 0)
			spawned += 1
		end
	end
	return spawned
end

local function tick()
	local on = Flags.enabled("physicalParts")
	local now = os.clock()
	if on and not pad then
		pad = buildPad()
	elseif not on and pad then
		pad:Destroy()
		pad = nil
	end
	for _, record in records do
		local part = record.part
		-- Backstop for the Destroying watch, checked before the fell-out-of-the-world test.
		if record.state == "bed" then
			local truck = record.truck
			if not truck or not truck.Parent or not part:FindFirstChild("BedWeld") then
				release(record)
			end
		end
		local expired = record.state == "loose" and now >= record.expiresAt
		if not on or expired or not part.Parent or part.Position.Y < -50 then
			remove(record)
		elseif record.state == "carried" then
			local root = rootOf(record.owner)
			local humanoid = record.owner.Character
				and record.owner.Character:FindFirstChildOfClass("Humanoid")
			if
				not root
				or not humanoid
				or humanoid.Health <= 0
				or humanoid.SeatPart
				or not part:FindFirstChild("CarryWeld")
				or (root.Position - part.Position).Magnitude > LEASH
			then
				PartWorldService.drop(record.owner)
			end
		elseif not part.Anchored then
			-- Idle parts are anchored to save physics; picking one up unanchors it.
			if part.AssemblyLinearVelocity.Magnitude < 0.5 then
				record.stillFor += 1
				if record.stillFor >= IDLE_SECONDS then
					part.Anchored = true
				end
			else
				record.stillFor = 0
			end
		end
	end
end

local function watchCharacter(character: Model)
	local function assign(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = CHARACTER_GROUP
		end
	end
	for _, d in character:GetDescendants() do
		assign(d)
	end
	character.DescendantAdded:Connect(assign)
end

local function watchPlayer(player: Player)
	player.CharacterAdded:Connect(watchCharacter)
	player.CharacterRemoving:Connect(function()
		PartWorldService.drop(player)
	end)
	if player.Character then
		watchCharacter(player.Character)
	end
end

function PartWorldService.start()
	PhysicsService:RegisterCollisionGroup(PART_GROUP)
	PhysicsService:RegisterCollisionGroup(CHARACTER_GROUP)
	-- Players walk through loose parts, so a part can never be used to launch anyone.
	PhysicsService:CollisionGroupSetCollidable(PART_GROUP, CHARACTER_GROUP, false)
	folder = Instance.new("Folder")
	folder.Name = "LooseParts"
	folder.Parent = Workspace

	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		confirming[player] = nil
		for _, record in records do
			if record.owner == player then
				remove(record)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(1)
			tick()
		end
	end)

	if RunService:IsStudio() then
		-- DevParts(player, action): "info", "pickup" (nearest own loose part), "drop", "spam" (30 pickups at
		-- once), "load" (the held part, else the nearest), "sell".
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevParts"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, action: string)
			local root = rootOf(player)
			local nearest: Record? = nil
			for _, record in records do
				if record.owner == player and record.state == "loose" and root then
					local d = (record.part.Position - root.Position).Magnitude
					if not nearest or d < (nearest.part.Position - root.Position).Magnitude then
						nearest = record
					end
				end
			end
			if action == "pickup" and nearest then
				print("[DevParts] pickup", PartWorldService.pickUp(player, nearest.uid))
			elseif action == "drop" then
				print("[DevParts] drop", PartWorldService.drop(player))
			elseif action == "spam" and nearest then
				local wins = 0
				for _ = 1, 30 do
					if PartWorldService.pickUp(player, nearest.uid) then
						wins += 1
					end
				end
				print("[DevParts] spam, successful pickups:", wins)
			elseif action == "load" then
				local target = carrying[player] or nearest
				if target then
					print("[DevParts] load", PartWorldService.load(player, target.uid))
				end
			elseif action == "sell" then
				local data = DataService.get(player)
				local before = if data then data.money else 0
				local paid = PartWorldService.sell(player)
				print("[DevParts] sell paid", paid, "money", before, "->", data and data.money)
			end
			local anchored, bed, bedValue = 0, 0, 0
			for _, record in records do
				if record.part.Anchored then
					anchored += 1
				end
				if record.state == "bed" and record.owner == player then
					bed += 1
					bedValue += record.sell
				end
			end
			print(
				string.format(
					"[DevParts] loose %d own %d bed %d bedValue %d anchored %d models %d carrying %s",
					looseCount(nil),
					looseCount(player),
					bed,
					bedValue,
					anchored,
					#folder:GetChildren(),
					tostring(carrying[player] ~= nil)
				)
			)
		end)
	end
end

return PartWorldService
