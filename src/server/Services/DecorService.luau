--!strict
-- DecorService: yard decorations and the trophy shelf (Config/Decor, Config/Trophies).
--   * Eight decoration spots around the yard edge; the owner buys items and places them from a board in the yard.
--   * A trophy shelf on the yard's north edge shows a small copy of every trophy you have found, so visitors see them.
-- The client only asks (DecorAction); the server checks the owner is in their own yard, the tier, ownership and
-- money (Ledger kind "decor"). Everything is cosmetic: anchored, non-colliding parts in the yard model.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Codex = require(ReplicatedStorage.Shared.Config.Codex)
local Decor = require(ReplicatedStorage.Shared.Config.Decor)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Trophies = require(ReplicatedStorage.Shared.Config.Trophies)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local DecorService = {}

local GROUND = 0.4 -- top of the yard pad

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- turns a cylinder's X axis to Y

type Builder = (folder: Instance, at: Vector3, ownerName: string) -> ()

local builders: { [string]: Builder } = {
	TireStack = function(folder, at)
		for i = 0, 2 do
			part(
				folder,
				"Tire",
				Vector3.new(1.1, 3.4, 3.4),
				CFrame.new(at + Vector3.new(0, 0.55 + i * 1.1, 0)) * UPRIGHT,
				Color3.fromRGB(28, 28, 30),
				Enum.Material.Rubber,
				Enum.PartType.Cylinder
			)
		end
	end,
	RedFlag = function(folder, at)
		part(
			folder,
			"Pole",
			Vector3.new(0.3, 10, 0.3),
			CFrame.new(at + Vector3.new(0, 5, 0)),
			Color3.fromRGB(190, 190, 195)
		)
		part(
			folder,
			"Cloth",
			Vector3.new(0.15, 2.4, 3.6),
			CFrame.new(at + Vector3.new(0, 8.6, 1.9)),
			Color3.fromRGB(200, 40, 40)
		)
	end,
	BlueFlag = function(folder, at)
		part(
			folder,
			"Pole",
			Vector3.new(0.3, 10, 0.3),
			CFrame.new(at + Vector3.new(0, 5, 0)),
			Color3.fromRGB(190, 190, 195)
		)
		part(
			folder,
			"Cloth",
			Vector3.new(0.15, 2.4, 3.6),
			CFrame.new(at + Vector3.new(0, 8.6, 1.9)),
			Color3.fromRGB(45, 90, 200)
		)
	end,
	OilDrums = function(folder, at)
		local colors = {
			Color3.fromRGB(40, 80, 170),
			Color3.fromRGB(190, 50, 45),
			Color3.fromRGB(50, 140, 70),
		}
		local spots =
			{ Vector3.new(-1.3, 1.5, 0), Vector3.new(1.3, 1.5, 0), Vector3.new(0, 1.5, 2.2) }
		for i, spot in spots do
			part(
				folder,
				"Drum",
				Vector3.new(3, 2.2, 2.2),
				CFrame.new(at + spot) * UPRIGHT,
				colors[i],
				Enum.Material.Metal,
				Enum.PartType.Cylinder
			)
		end
	end,
	CrateStack = function(folder, at)
		local wood = Color3.fromRGB(150, 110, 60)
		part(
			folder,
			"Crate",
			Vector3.new(3, 3, 3),
			CFrame.new(at + Vector3.new(0, 1.5, 0)),
			wood,
			Enum.Material.Wood
		)
		part(
			folder,
			"Crate",
			Vector3.new(3, 3, 3),
			CFrame.new(at + Vector3.new(3.2, 1.5, 0.4)) * CFrame.Angles(0, 0.2, 0),
			wood,
			Enum.Material.Wood
		)
		part(
			folder,
			"Crate",
			Vector3.new(3, 3, 3),
			CFrame.new(at + Vector3.new(1.4, 4.5, 0.2)) * CFrame.Angles(0, -0.15, 0),
			wood,
			Enum.Material.Wood
		)
	end,
	LampPost = function(folder, at)
		part(
			folder,
			"Pole",
			Vector3.new(0.5, 9, 0.5),
			CFrame.new(at + Vector3.new(0, 4.5, 0)),
			Color3.fromRGB(60, 60, 66),
			Enum.Material.Metal
		)
		local head = part(
			folder,
			"Lamp",
			Vector3.new(1.6, 0.9, 1.6),
			CFrame.new(at + Vector3.new(0, 9.3, 0)),
			Color3.fromRGB(255, 225, 130),
			Enum.Material.Neon
		)
		local light = Instance.new("PointLight")
		light.Range = 26
		light.Brightness = 1.5
		light.Color = Color3.fromRGB(255, 225, 150)
		light.Parent = head
	end,
	Tree = function(folder, at)
		part(
			folder,
			"Trunk",
			Vector3.new(1.2, 6, 1.2),
			CFrame.new(at + Vector3.new(0, 3, 0)),
			Color3.fromRGB(95, 65, 40),
			Enum.Material.Wood
		)
		part(
			folder,
			"Leaves",
			Vector3.new(7, 7, 7),
			CFrame.new(at + Vector3.new(0, 8.5, 0)),
			Color3.fromRGB(55, 130, 60),
			Enum.Material.Grass,
			Enum.PartType.Ball
		)
		part(
			folder,
			"Leaves",
			Vector3.new(5, 5, 5),
			CFrame.new(at + Vector3.new(1.4, 12, 0.6)),
			Color3.fromRGB(65, 150, 70),
			Enum.Material.Grass,
			Enum.PartType.Ball
		)
	end,
	NeonSign = function(folder, at, ownerName)
		for _, x in { -5, 5 } do
			part(
				folder,
				"Post",
				Vector3.new(0.5, 7, 0.5),
				CFrame.new(at + Vector3.new(x, 3.5, 0)),
				Color3.fromRGB(50, 50, 56),
				Enum.Material.Metal
			)
		end
		local board = part(
			folder,
			"Board",
			Vector3.new(11, 3, 0.4),
			CFrame.new(at + Vector3.new(0, 7.5, 0)),
			Color3.fromRGB(15, 15, 22)
		)
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local gui = Instance.new("SurfaceGui")
			gui.Face = face
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.LightInfluence = 0
			gui.Parent = board
			local text = Instance.new("TextLabel")
			text.Size = UDim2.fromScale(1, 1)
			text.BackgroundTransparency = 1
			text.TextScaled = true
			text.Font = Enum.Font.GothamBold
			text.TextColor3 = Color3.fromRGB(255, 90, 200)
			text.Text = string.upper(ownerName) .. "'S GARAGE"
			text.Parent = gui
		end
	end,
	GoldStatue = function(folder, at)
		part(
			folder,
			"Pedestal",
			Vector3.new(4, 2, 7),
			CFrame.new(at + Vector3.new(0, 1, 0)),
			Color3.fromRGB(110, 110, 118),
			Enum.Material.Concrete
		)
		local gold = Color3.fromRGB(240, 190, 55)
		part(
			folder,
			"Body",
			Vector3.new(2.8, 1.2, 5.6),
			CFrame.new(at + Vector3.new(0, 2.6, 0)),
			gold,
			Enum.Material.Metal
		)
		part(
			folder,
			"Cab",
			Vector3.new(2.6, 1.1, 2.4),
			CFrame.new(at + Vector3.new(0, 3.75, -0.9)),
			gold,
			Enum.Material.Metal
		)
		for _, x in { -1.6, 1.6 } do
			for _, z in { -1.8, 1.8 } do
				part(
					folder,
					"Wheel",
					Vector3.new(0.6, 1.4, 1.4),
					CFrame.new(at + Vector3.new(x, 2.1, z)),
					gold,
					Enum.Material.Metal,
					Enum.PartType.Cylinder
				)
			end
		end
	end,
}

local function foldersFor(model: Model, name: string): Folder
	local folder = model:FindFirstChild(name)
	if folder and folder:IsA("Folder") then
		folder:ClearAllChildren()
		return folder
	end
	local fresh = Instance.new("Folder")
	fresh.Name = name
	fresh.Parent = model
	return fresh
end

local function buildShelf(
	model: Model,
	origin: Vector3,
	size: number,
	data: { discoveries: { [string]: boolean } }
)
	local folder = foldersFor(model, "TrophyShelf")
	local at = origin + Vector3.new(size / 2, GROUND, 3)
	local count = #Trophies
	local width = 3 + count * 2.6
	part(
		folder,
		"Shelf",
		Vector3.new(width, 0.8, 2.4),
		CFrame.new(at + Vector3.new(0, 1.6, 0)),
		Color3.fromRGB(70, 50, 35),
		Enum.Material.Wood
	)
	for _, x in { -width / 2 + 0.5, width / 2 - 0.5 } do
		part(
			folder,
			"Leg",
			Vector3.new(0.6, 1.6, 2),
			CFrame.new(at + Vector3.new(x, 0.8, 0)),
			Color3.fromRGB(55, 40, 28),
			Enum.Material.Wood
		)
	end
	local found = 0
	for i, mount in Trophies do
		local x = (i - (count + 1) / 2) * 2.6
		local have = data.discoveries[Codex.discoveryKey(mount.id)] == true
		if have then
			found += 1
			-- A small copy of the truck mount: scale its longest side down to about 1.6 studs.
			local longest = math.max(mount.size.X, mount.size.Y, mount.size.Z)
			local scale = math.min(1, 1.6 / longest)
			local p = part(
				folder,
				"Trophy",
				mount.size * scale,
				CFrame.new(at + Vector3.new(x, 2 + (mount.size.Y * scale) / 2, 0)),
				mount.color,
				mount.material,
				mount.shape
			)
			p.Transparency = mount.transparency or 0
		else
			part(
				folder,
				"Empty",
				Vector3.new(1.2, 0.1, 1.2),
				CFrame.new(at + Vector3.new(x, 2.05, 0)),
				Color3.fromRGB(40, 32, 25),
				Enum.Material.Wood
			)
		end
	end
	local board = part(
		folder,
		"Plaque",
		Vector3.new(width, 1.2, 0.2),
		CFrame.new(at + Vector3.new(0, 3.9, -1)),
		Color3.fromRGB(20, 20, 26)
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.TextScaled = true
	text.Font = Enum.Font.GothamBold
	text.TextColor3 = Color3.fromRGB(240, 190, 70)
	text.Text = string.format("TROPHIES %d / %d", found, count)
	text.Parent = gui
	model:SetAttribute("TrophiesFound", found)
end

-- Rebuilds every decoration, the shelf and the decor board in a player's yard.
function DecorService.refresh(player: Player)
	local state = PlotService.get(player)
	local data = DataService.get(player)
	if not state or not data then
		return
	end
	local size = state.cells * Yard.CELL
	local folder = foldersFor(state.model, "Decor")
	for slot, id in Decor.placed(data.unlocks) do
		local build = builders[id]
		if build then
			local offset = Decor.slotOffset(slot, size)
			local at = state.origin + Vector3.new(offset.X, GROUND, offset.Y)
			local group = Instance.new("Folder")
			group.Name = "Slot" .. slot
			group.Parent = folder
			build(group, at, player.DisplayName)
		end
	end
	buildShelf(state.model, state.origin, size, data)
	-- The board that opens the decor panel (owner only), beside the gate.
	local board = state.model:FindFirstChild("DecorBoard")
	if board then
		board:Destroy()
	end
	local sign = part(
		state.model,
		"DecorBoard",
		Vector3.new(4, 3, 0.4),
		CFrame.new(state.origin + Vector3.new(size / 2 + 4, 2.2, size - 2)),
		Color3.fromRGB(120, 85, 50),
		Enum.Material.Wood
	)
	sign.CanQuery = true
	local post = part(
		state.model,
		"DecorBoardPost",
		Vector3.new(0.5, 2, 0.5),
		CFrame.new(state.origin + Vector3.new(size / 2 + 4, 1, size - 2)),
		Color3.fromRGB(70, 50, 35),
		Enum.Material.Wood
	)
	post.Name = "DecorBoardPost"
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Yard decor"
	prompt.ObjectText = "Decorate your yard"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = sign
	RateLimit.connectPrompt(prompt, "DecorService.prompt", function(who: Player)
		if who == player then
			DecorService.push(who, true)
		end
	end)
end

function DecorService.state(
	player: Player
): { owned: { [string]: boolean }, placed: { [number]: string } }?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local owned: { [string]: boolean } = {}
	for _, item in Decor.LIST do
		if data.unlocks[Decor.ownedKey(item.id)] == true then
			owned[item.id] = true
		end
	end
	return { owned = owned, placed = Decor.placed(data.unlocks) }
end

function DecorService.push(player: Player, open: boolean?)
	local state = DecorService.state(player)
	if state then
		Remotes.get("DecorState")
			:FireClient(player, { owned = state.owned, placed = state.placed, open = open })
	end
end

local function inOwnYard(player: Player): boolean
	local state = PlotService.get(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not state or not root or not root:IsA("BasePart") then
		return false
	end
	local size = state.cells * Yard.CELL
	local rel = root.Position - state.origin
	return rel.X > -12 and rel.X < size + 12 and rel.Z > -12 and rel.Z < size + 12
end

function DecorService.buy(player: Player, id: unknown): (boolean, string)
	local item = if typeof(id) == "string" then Decor.byId(id) else nil
	local data = DataService.get(player)
	if not item or not data then
		return false, "Unknown item."
	end
	if data.unlocks[Decor.ownedKey(item.id)] then
		return false, "You already own that."
	end
	if not inOwnYard(player) then
		return false, "Go to your yard to buy decorations."
	end
	local tier = (if data.unlocks["tier_1"] then 1 else 0)
		+ (if data.unlocks["tier_2"] then 1 else 0)
	if tier < item.unlockTier then
		return false, string.format("%s needs Tier %d.", item.name, item.unlockTier)
	end
	if not Ledger.sink(player, "decor", item.price) then
		return false, "Not enough money."
	end
	data.unlocks[Decor.ownedKey(item.id)] = true
	DataService.markDirty(player)
	return true, "Bought " .. item.name .. "."
end

-- Puts an owned item in a slot (replacing what was there), or clears the slot when id is nil or "".
function DecorService.place(player: Player, slot: unknown, id: unknown): (boolean, string)
	local data = DataService.get(player)
	if
		not data
		or typeof(slot) ~= "number"
		or slot ~= math.floor(slot)
		or slot < 1
		or slot > Decor.SLOT_COUNT
	then
		return false, "Pick a spot."
	end
	if not inOwnYard(player) then
		return false, "Go to your yard to place decorations."
	end
	local item = if typeof(id) == "string" and id ~= "" then Decor.byId(id) else nil
	if typeof(id) == "string" and id ~= "" and not item then
		return false, "Unknown item."
	end
	if item and data.unlocks[Decor.ownedKey(item.id)] ~= true then
		return false, "Buy that first."
	end
	for _, other in Decor.LIST do
		data.unlocks[Decor.slotKey(slot, other.id)] = nil
		-- One copy of an item is shown in one spot: moving it clears its old spot.
		if item and other.id == item.id then
			for s = 1, Decor.SLOT_COUNT do
				data.unlocks[Decor.slotKey(s, other.id)] = nil
			end
		end
	end
	if item then
		data.unlocks[Decor.slotKey(slot, item.id)] = true
	end
	DataService.markDirty(player)
	DecorService.refresh(player)
	return true, if item then item.name .. " placed." else "Spot cleared."
end

function DecorService.start()
	Remotes.get("DecorAction").OnServerEvent
		:Connect(function(player: Player, kind: unknown, a: unknown, b: unknown)
			if not RateLimit.allow(player, "DecorAction") then
				return
			end
			local ok, message = false, ""
			if kind == "buy" then
				ok, message = DecorService.buy(player, a)
				if ok then
					NotifyService.send(player, message)
					DecorService.push(player, true)
					return
				end
			elseif kind == "place" then
				ok, message = DecorService.place(player, a, b)
			else
				return
			end
			NotifyService.send(player, message)
			DecorService.push(player, true)
		end)
	PlotService.claimed.Event:Connect(function(player: Player)
		DecorService.refresh(player)
	end)
	-- Players already in game when this service starts (it normally starts first, so this is rare).
	for _, player in Players:GetPlayers() do
		task.defer(DecorService.refresh, player)
	end
end

return DecorService
