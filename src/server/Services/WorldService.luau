--!strict
-- WorldService: builds the GRAY-BOX Westfield starter field at runtime so the core loop is playable
-- before real art exists. Everything here is placeholder geometry made of Parts.
--   * Salvage objects (tagged "Salvage", attribute SalvageType) with hold-to-dismantle prompts
--   * Local Scrap Dealer with a "sell all" prompt
--   * leaderstats (Money, Items) so progress is visible
-- Replace the Parts with real models later; keep the tags/attributes/prompt wiring.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local SalvageObjects = require(ReplicatedStorage.Shared.Config.SalvageObjects)
local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local SalvageService = require(script.Parent.SalvageService)

local WorldService = {}

local LOOKS: { [string]: { size: Vector3, color: Color3 } } = {
	Appliance = { size = Vector3.new(3, 4, 3), color = Color3.fromRGB(225, 225, 230) },
	MetalCrate = { size = Vector3.new(3, 3, 3), color = Color3.fromRGB(110, 115, 120) },
	ElectricalCabinet = { size = Vector3.new(2.5, 5, 2), color = Color3.fromRGB(90, 130, 110) },
}

local SALVAGE_ORDER = { "Appliance", "MetalCrate", "ElectricalCabinet" }
local OBJECT_COUNT = 14

local function addLabel(part: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 36)
	gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 1.5, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 60
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.4
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
end

local function makeSalvage(typeId: string, position: Vector3, parent: Instance)
	local def = SalvageObjects[typeId]
	local look = LOOKS[typeId]

	local model = Instance.new("Model")
	model.Name = def.displayName

	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.Size = look.size
	body.Color = look.color
	body.Material = Enum.Material.Metal
	body.Position = position + Vector3.new(0, look.size.Y / 2, 0)
	body.Parent = model
	model.PrimaryPart = body

	model:SetAttribute("SalvageType", typeId)
	model:SetAttribute("Stage", 0)
	model:SetAttribute("Depleted", false)

	addLabel(body, def.displayName)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Dismantle"
	prompt.ObjectText = def.displayName
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player: Player)
		SalvageService.dismantleStep(player, model)
	end)

	-- State-driven look: more transparent as stages progress, hidden when depleted.
	local function refresh()
		local depleted = model:GetAttribute("Depleted") == true
		local stage = model:GetAttribute("Stage")
		local stageNum = if typeof(stage) == "number" then stage else 0
		body.Transparency = if depleted then 1 else 0.5 * (stageNum / def.stages)
		body.CanCollide = not depleted
		prompt.Enabled = not depleted
	end
	model:GetAttributeChangedSignal("Stage"):Connect(refresh)
	model:GetAttributeChangedSignal("Depleted"):Connect(refresh)

	model.Parent = parent
	CollectionService:AddTag(model, "Salvage")
end

local function makeDealer(position: Vector3, parent: Instance)
	local stand = Instance.new("Part")
	stand.Name = "LocalScrapDealer"
	stand.Anchored = true
	stand.Size = Vector3.new(10, 7, 6)
	stand.Color = Color3.fromRGB(60, 150, 80)
	stand.Material = Enum.Material.Concrete
	stand.Position = position + Vector3.new(0, 3.5, 0)
	stand.Parent = parent
	addLabel(stand, "Local Scrap Dealer")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Sell all"
	prompt.ObjectText = "Local Scrap Dealer"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = stand
	prompt.Triggered:Connect(function(player: Player)
		local data = DataService.get(player)
		if not data then
			return
		end
		-- Snapshot keys first: sellAll mutates the inventory table.
		local ids = {}
		for materialId in data.inventory do
			if Materials[materialId] then
				table.insert(ids, materialId)
			end
		end
		for _, materialId in ids do
			EconomyService.sellAll(player, materialId)
		end
	end)
end

local function setupStats(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	local money = Instance.new("IntValue")
	money.Name = "Money"
	money.Parent = stats
	local items = Instance.new("IntValue")
	items.Name = "Items"
	items.Parent = stats
	stats.Parent = player

	task.spawn(function()
		while player.Parent do
			local data = DataService.get(player)
			if data then
				money.Value = math.floor(data.money)
				local total = 0
				for materialId, qty in data.inventory do
					if Materials[materialId] then
						total += qty
					end
				end
				items.Value = total
			end
			task.wait(0.5)
		end
	end)
end

function WorldService.start()
	local field = Instance.new("Folder")
	field.Name = "WestfieldStarterField"
	field.Parent = Workspace

	makeDealer(Vector3.new(0, 0, -30), field)

	for i = 1, OBJECT_COUNT do
		local angle = (i / OBJECT_COUNT) * math.pi * 2
		local radius = 45 + (i % 3) * 15
		local pos = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		makeSalvage(SALVAGE_ORDER[(i % #SALVAGE_ORDER) + 1], pos, field)
	end

	Players.PlayerAdded:Connect(setupStats)
	for _, player in Players:GetPlayers() do
		setupStats(player)
	end
end

return WorldService
