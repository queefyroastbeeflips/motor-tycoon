--!strict
-- PartWorldService (BUILD_QUEUE_V2 V2-3): stripped parts as real objects you can pick up, carry and drop.
-- Off unless Flags.physicalParts (and it needs Flags.partRarity, which makes the rolls).
-- Design: docs/DESIGN/PHYSICAL_PARTS_TECH.md.
--
-- The `records` table is the truth; a part model is only its view. Every change of state happens here without
-- yielding, so one record can never be picked up, dropped or removed twice.
-- Parts are NOT worth money yet: stripping still pays materials. Before V2-4 lets parts be sold, that payout must
-- switch off while this flag is on, or every wreck pays twice.
-- NOT built yet: throwing, beds, stash and saving (a leaving player's parts are removed).

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local PartCatalog = require(game.ReplicatedStorage.Shared.Config.PartCatalog)
local PartRoutes = require(game.ReplicatedStorage.Shared.Config.PartRoutes)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local BundleService = require(script.Parent.BundleService)
local CargoService = require(script.Parent.CargoService)
local NotifyService = require(script.Parent.NotifyService)
local PartRollService = require(script.Parent.PartRollService)

local PartWorldService = {}

local PER_PLAYER = 12 -- loose or carried
local PER_SERVER = 150
local DESPAWN_SECONDS = 300
local PICKUP_RANGE = 10
local LEASH = 25 -- a carried part further than this from its carrier is let go
local FOOT_MAX_WEIGHT = 40
local IDLE_SECONDS = 3
local MAX_SLOW = 0.5
local SLOW_PER_WEIGHT = 0.012
local PART_GROUP, CHARACTER_GROUP = "LooseParts", "Characters"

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
	carried: boolean,
	expiresAt: number,
	stillFor: number,
}

local records: { [number]: Record } = {}
local carrying: { [Player]: Record } = {}
local nextUid = 0
local folder: Folder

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

local function remove(record: Record)
	if records[record.uid] ~= record then
		return
	end
	records[record.uid] = nil
	if carrying[record.owner] == record then
		carrying[record.owner] = nil
		record.owner:SetAttribute("CarryingPart", nil)
		setMovement(record.owner, nil)
	end
	record.part:Destroy()
end

local function ownedCount(player: Player): number
	local n = 0
	for _, record in records do
		if record.owner == player then
			n += 1
		end
	end
	return n
end

local function totalCount(): number
	local n = 0
	for _ in records do
		n += 1
	end
	return n
end

-- The loose part this player would miss least: lowest rarity first, then the oldest.
local function leastWanted(player: Player): Record?
	local best: Record? = nil
	for _, record in records do
		if record.owner == player and not record.carried then
			if
				not best
				or record.rarity < best.rarity
				or (record.rarity == best.rarity and record.uid < best.uid)
			then
				best = record
			end
		end
	end
	return best
end

function PartWorldService.drop(player: Player): boolean
	local record = carrying[player]
	if not record then
		return false
	end
	carrying[player] = nil
	player:SetAttribute("CarryingPart", nil)
	setMovement(player, nil)
	record.carried = false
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
	if not record or record.carried then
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
	local part = record.part
	record.carried = true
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

local function build(owner: Player, roll: PartRollService.Roll, position: Vector3): Record?
	local def = PartCatalog.byId[roll.defId]
	local row = PartRoutes.row(roll.defId, roll.rarity, roll.condition)
	if not def or not row then
		return nil
	end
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

	local record: Record = {
		uid = uid,
		owner = owner,
		defId = roll.defId,
		rarity = roll.rarity,
		condition = roll.condition,
		part = part,
		prompt = prompt,
		carried = false,
		expiresAt = os.clock() + DESPAWN_SECONDS,
		stillFor = 0,
	}
	records[uid] = record
	RateLimit.connectPrompt(prompt, "PartWorld.part", function(who: Player)
		if records[uid] ~= record then
			return
		end
		if record.carried and record.owner == who then
			PartWorldService.drop(who)
		else
			PartWorldService.pickUp(who, uid)
		end
	end)
	part.Parent = folder
	part:SetNetworkOwner(nil)
	return record
end

-- Pops the rolled parts out around the wreck. Returns how many appeared.
function PartWorldService.spawnFor(
	player: Player,
	rolls: { PartRollService.Roll },
	center: Vector3
): number
	if not folder or not Flags.enabled("physicalParts") then
		return 0
	end
	local spawned = 0
	for i, roll in rolls do
		if ownedCount(player) >= PER_PLAYER then
			local old = leastWanted(player)
			if not old then
				break
			end
			remove(old)
		end
		if totalCount() >= PER_SERVER then
			break
		end
		local angle = i / #rolls * math.pi * 2
		local out = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local record = build(player, roll, center + out * 4 + Vector3.new(0, 3, 0))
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
	for _, record in records do
		local part = record.part
		local expired = not record.carried and now >= record.expiresAt
		if not on or expired or not part.Parent or part.Position.Y < -50 then
			remove(record)
		elseif record.carried then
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
		-- DevParts(player, action): "info", "pickup" (nearest own part), "drop", "spam" (30 pickups at once).
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevParts"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, action: string)
			local root = rootOf(player)
			local nearest: Record? = nil
			for _, record in records do
				if record.owner == player and not record.carried and root then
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
			end
			local anchored = 0
			for _, record in records do
				if record.part.Anchored then
					anchored += 1
				end
			end
			print(
				string.format(
					"[DevParts] total %d own %d anchored %d models %d carrying %s",
					totalCount(),
					ownedCount(player),
					anchored,
					#folder:GetChildren(),
					tostring(carrying[player] ~= nil)
				)
			)
		end)
	end
end

return PartWorldService
