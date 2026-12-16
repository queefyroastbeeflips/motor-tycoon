--!strict
-- WorldService: builds the GRAY-BOX Westfield starter field at runtime so the core loop is playable
-- before real art exists. Everything here is placeholder geometry made of Parts.
--   * Salvage objects (tagged "Salvage", attribute SalvageType) with hold-to-dismantle prompts
--   * Local Scrap Dealer with a "sell all" prompt
--   * leaderstats (Money, Items) so progress is visible
-- Replace the Parts with real models later; keep the tags/attributes/prompt wiring.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Machines = require(ReplicatedStorage.Shared.Config.Machines)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Pricing = require(ReplicatedStorage.Shared.Config.Pricing)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)
local SalvageObjects = require(ReplicatedStorage.Shared.Config.SalvageObjects)
local DataService = require(script.Parent.DataService)
local TradeLocks = require(script.Parent.TradeLocks)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Range = require(script.Parent.Parent.Util.Range)
local EconomyService = require(script.Parent.EconomyService)
local MachineService = require(script.Parent.MachineService)
local NotifyService = require(script.Parent.NotifyService)
local SalvageService = require(script.Parent.SalvageService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local VehicleService = require(script.Parent.VehicleService)
local CargoService = require(script.Parent.CargoService)
local Flags = require(script.Parent.Parent.Flags)
local TruckStock = require(script.Parent.TruckStock)
local PlotService = require(script.Parent.PlotService)
local ContractService = require(script.Parent.ContractService)
local BarnService = require(script.Parent.BarnService)
local CodexService = require(script.Parent.CodexService)
local WeatherService = require(script.Parent.WeatherService)
local BundleService = require(script.Parent.BundleService)
local WreckClassService = require(script.Parent.WreckClassService)

local TruckFit = require(ReplicatedStorage.Shared.Config.TruckFit)
local Vehicles = require(ReplicatedStorage.Shared.Config.Vehicles)

local WorldService = {}

local LOOKS: { [string]: { size: Vector3, color: Color3 } } = {
	Appliance = { size = Vector3.new(3, 4, 3), color = Color3.fromRGB(225, 225, 230) },
	MetalCrate = { size = Vector3.new(3, 3, 3), color = Color3.fromRGB(110, 115, 120) },
	ElectricalCabinet = { size = Vector3.new(2.5, 5, 2), color = Color3.fromRGB(90, 130, 110) },
	CarWreck = { size = Vector3.new(6, 3, 12), color = Color3.fromRGB(120, 70, 50) },
	PileupWreck = { size = Vector3.new(6, 3, 12), color = Color3.fromRGB(80, 80, 90) },
	SpillCrate = { size = Vector3.new(3, 3, 3), color = Color3.fromRGB(200, 170, 70) },
	NightWreck = { size = Vector3.new(6, 3, 12), color = Color3.fromRGB(30, 45, 60) },
	StormWreck = { size = Vector3.new(6, 3, 12), color = Color3.fromRGB(70, 80, 90) },
	GhostWreck = { size = Vector3.new(6, 3, 12), color = Color3.fromRGB(190, 230, 255) },
	RadioWreck = { size = Vector3.new(6, 3, 12), color = Color3.fromRGB(60, 70, 55) },
}

local SALVAGE_ORDER = { "Appliance", "MetalCrate", "ElectricalCabinet" }
local OBJECT_COUNT = 14

local function addLabel(part: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 36)
	gui.StudsOffset = Vector3.new(0, part.Size.Y / 2 + 1.5, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 40 -- clean screen: signs only show when you are close, so a row of shops is not a wall of labels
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

local function makeSalvage(typeId: string, position: Vector3, parent: Instance): Model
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
	-- Where it spawned decides its pay (Config/RegionEconomy), even after it is towed home.
	local region = Regions.at(position.X, position.Z)
	model:SetAttribute("SpawnRegion", if region then region.id else "Wilderness")
	model:SetAttribute("Stage", 0)
	model:SetAttribute("Depleted", false)

	addLabel(body, def.displayName)
	SalvageService.applyMutation(model)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Dismantle"
	prompt.ObjectText = def.displayName
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		SalvageService.dismantleStep(player, model)
	end)

	-- State-driven look: more transparent as stages progress, hidden when depleted.
	local function refresh()
		local depleted = model:GetAttribute("Depleted") == true
		local stage = model:GetAttribute("Stage")
		local stageNum = if typeof(stage) == "number" then stage else 0
		-- A stripped wreck is hidden, unless it left a shell for the Car Crusher (V2-6).
		local shell = model:GetAttribute("Shell") == true
		body.Transparency = if depleted
			then (if shell then 0.35 else 1)
			else 0.5 * math.min(1, stageNum / (WreckClassService.stages(model) or def.stages))
		body.CanCollide = not depleted or shell
		prompt.Enabled = not depleted
	end
	model:GetAttributeChangedSignal("Stage"):Connect(refresh)
	model:GetAttributeChangedSignal("Depleted"):Connect(refresh)
	model:GetAttributeChangedSignal("Shell"):Connect(refresh)

	model.Parent = parent
	CollectionService:AddTag(model, "Salvage")
	return model
end

-- Q13: wrecks and crates from the event, night, storm, ghost and radio spawners must never land on a road (a stranger
-- would be walled in). Keep SAFE_MARGIN studs of shoulder clear of every carriageway edge: if a roll is too close,
-- step outward in rings until a spot is clear. The field's own scatter (Q14) goes through offRoad too.
local SAFE_MARGIN = 8

-- The row of town buildings: salvage placed in here ends up hidden inside a shop.
local function inShopRow(position: Vector3): boolean
	return math.abs(position.X) <= 68 and position.Z >= -48 and position.Z <= -16
end

local function offRoad(position: Vector3): Vector3
	if Roads.clearance(position) >= SAFE_MARGIN and not inShopRow(position) then
		return position
	end
	for ring = 1, 14 do
		local distance = ring * 6
		for k = 0, 7 do
			local angle = k * math.pi / 4
			local candidate = position
				+ Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)
			if Roads.clearance(candidate) >= SAFE_MARGIN and not inShopRow(candidate) then
				return candidate
			end
		end
	end
	return position
end

WorldService.spawnSalvage = function(typeId: string, position: Vector3, parent: Instance): Model
	return makeSalvage(typeId, offRoad(position), parent)
end

local WRECK_SPOTS = { 20, 100, 160, 215 } -- degrees around the field, radius 105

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
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		local data = DataService.get(player)
		if not data then
			return
		end
		-- FULL LOAD (LAUNCH_SPECS L2): measured on the parked truck before anything is sold.
		local truck = TruckStock.nearby(player)
		local fullLoadBonus = 0
		if truck then
			local truckValue = 0
			for materialId, qty in truck.cargo do
				local def = Materials[materialId]
				if def and def.rawValue > 0 then
					truckValue += def.rawValue * qty
				end
			end
			fullLoadBonus = Pricing.fullLoadBonus(
				CargoService.weight(truck),
				CargoService.capacity(truck),
				truckValue
			)
		end
		-- Snapshot keys first: sellAll mutates the inventory table.
		local ids = {}
		for materialId in Materials do
			if TruckStock.count(player, data, materialId) > 0 then
				table.insert(ids, materialId)
			end
		end
		-- While the goal is "run scrap through your machine", Sell all must not sell the scrap that goal needs.
		local done = data.tutorial.done
		local reserve = if done.place_machine and not done.process then 10 else 0
		local moneyBefore = data.money
		for _, materialId in ids do
			local keep = if materialId == "MixedScrap"
				then math.min(reserve, TruckStock.count(player, data, materialId))
				else 0
			EconomyService.sellAll(player, materialId, keep)
			if keep > 0 then
				NotifyService.send(
					player,
					string.format("Kept %d Mixed Scrap for your machine", keep)
				)
			end
		end
		if fullLoadBonus > 0 and EconomyService.payBonus(player, fullLoadBonus) then
			NotifyService.send(player, string.format("FULL LOAD! +5%% bonus: +$%d", fullLoadBonus))
			player:SetAttribute("FullLoadAt", os.clock()) -- the client stamps it (Combo.client)
			BadgeAwardService.award(player, "full_load")
			pcall(function() -- C115
				require(script.Parent.JobService).note(player, "full_load", nil, 1)
			end)
		end
		-- Personal best: the biggest single Sell all (Stats panel).
		local sale = data.money - moneyBefore
		local best = (data.discoveries :: any).best_sale
		if sale > 0 and (typeof(best) ~= "number" or sale > best) then
			(data.discoveries :: any).best_sale = sale
		end
	end)
end

local function makeShop(shopId: string, label: string, position: Vector3, parent: Instance)
	local stand = Instance.new("Part")
	stand.Name = shopId
	stand.Anchored = true
	stand.Size = Vector3.new(12, 8, 8)
	stand.Color = Color3.fromRGB(70, 90, 160)
	stand.Material = Enum.Material.Concrete
	stand.Position = position + Vector3.new(0, 4, 0)
	stand:SetAttribute("ShopId", shopId)
	CollectionService:AddTag(stand, Range.SHOP_TAG)
	stand.Parent = parent
	addLabel(stand, label)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Browse"
	prompt.ObjectText = label
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = stand
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		Remotes.get("OpenShop"):FireClient(player, shopId)
	end)
end

-- One station per recipe. Runs as many full batches as the player's inventory allows (max 20).
local function makeStation(
	machineId: string,
	recipeIndex: number,
	position: Vector3,
	parent: Instance
)
	local def = Machines[machineId]
	local recipe = def.recipes[recipeIndex]

	local part = Instance.new("Part")
	part.Name = machineId .. "_" .. recipeIndex
	part.Anchored = true
	part.Size = Vector3.new(6, 5, 6)
	part.Color = Color3.fromRGB(200, 120, 40)
	part.Material = Enum.Material.DiamondPlate
	part.Position = position + Vector3.new(0, 2.5, 0)
	part.Parent = parent

	local inputName = Materials[recipe.input].displayName
	local outputName = Materials[recipe.output].displayName
	addLabel(part, string.format("%s: %s", def.displayName, inputName))

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Process"
	prompt.ObjectText = string.format("%s -> %s", inputName, outputName)
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		MachineService.runStation(player, machineId, recipeIndex)
	end)
end

-- Garage delivery: the free starter pickup always, plus the utility trailer if the player owns it.
local function deliverVehicles(player: Player, groundCFrame: CFrame)
	local data = DataService.get(player)
	local unlocks = if data then data.unlocks else {}
	-- Best owned truck wins: Off-Road 4x4, then Heavy-Duty, else the free starter.
	local vehicleId: string? = nil
	-- A truck the player picked with the garage "Swap truck" prompt wins (it must still be owned).
	for id, def in Vehicles do
		local have = id == "StarterPickup" or unlocks["owned_" .. id] == true -- the free one has no key
		if def.driveable and unlocks["pick_" .. id] == true and have then
			vehicleId = id
		end
	end
	if vehicleId == nil then
		if unlocks["owned_Offroad4x4"] == true then
			vehicleId = "Offroad4x4"
		elseif unlocks["owned_HeavyPickup"] == true then
			vehicleId = "HeavyPickup"
		end
	end
	local label = if vehicleId
		then string.lower(Vehicles[vehicleId].displayName)
		else "starter pickup"
	local refused = data
		and TruckFit.refusal(
			unlocks,
			data.truckCargo,
			vehicleId or "StarterPickup",
			Flags.enabled("recipes")
		)
	if refused then
		NotifyService.send(player, refused)
		return
	end
	VehicleService.spawnPickup(player, groundCFrame, vehicleId)
	CargoService.attachPrompts(player)
	if data and data.unlocks["owned_UtilityTrailer"] then
		VehicleService.spawnTrailer(player)
		NotifyService.send(player, "Your pickup and utility trailer are ready. Hop in!")
	else
		NotifyService.send(player, string.format("Your %s is ready. Hop in!", label))
	end
end

-- Cycles the garage pick through the drivable trucks the player owns (starter pickup included).
-- Saved as exactly one unlocks["pick_<id>"] key. Returns the display name picked, or nil if only the starter.
local DRIVE_ORDER = {
	"StarterPickup",
	"HeavyPickup",
	"Offroad4x4",
	"TowTruck",
	"RecoveryBuggy",
	"HeavyWrecker",
	"Flatbed",
	"MudCrawler",
}
function WorldService.cycleTruck(player: Player): string?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local owned: { string } = {}
	for _, id in DRIVE_ORDER do
		-- A vehicle that is in a trade right now cannot be picked.
		if
			(id == "StarterPickup" or data.unlocks["owned_" .. id] == true)
			and not TradeLocks.has(player.UserId, "vehicle", id)
		then
			table.insert(owned, id)
		end
	end
	if #owned < 2 then
		return nil
	end
	local current = 1
	for i, id in owned do
		if data.unlocks["pick_" .. id] == true then
			current = i
		end
	end
	local nextId = owned[current % #owned + 1]
	for _, id in DRIVE_ORDER do
		data.unlocks["pick_" .. id] = nil
	end
	data.unlocks["pick_" .. nextId] = true
	DataService.markDirty(player)
	return Vehicles[nextId].displayName
end

local function makeGarage(position: Vector3, parent: Instance)
	local pad = Instance.new("Part")
	pad.Name = "StarterGarage"
	pad.Anchored = true
	pad.Size = Vector3.new(10, 6, 6)
	pad.Color = Color3.fromRGB(170, 120, 40)
	pad.Material = Enum.Material.Concrete
	pad.Position = position + Vector3.new(0, 3, 0)
	pad.Parent = parent
	addLabel(pad, "Starter Garage")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Get your truck"
	prompt.ObjectText = "Starter Garage"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		-- Spawn in front of the garage, facing away from it (front of the truck is -Z).
		deliverVehicles(
			player,
			CFrame.new(position + Vector3.new(0, 0, 24)) * CFrame.Angles(0, math.pi, 0)
		)
	end)

	-- Second prompt (F): cycle which owned truck the garage hands out next.
	local swap = Instance.new("ProximityPrompt")
	swap.Name = "SwapPrompt"
	swap.ActionText = "Swap truck"
	swap.ObjectText = "Starter Garage"
	swap.KeyboardKeyCode = Enum.KeyCode.F
	swap.UIOffset = Vector2.new(0, -70) -- all three share the pad: without offsets they are drawn on one spot
	swap.HoldDuration = 0.3
	swap.MaxActivationDistance = 12
	swap.RequiresLineOfSight = false
	swap.Parent = pad
	RateLimit.connectPrompt(swap, "WorldService.prompt", function(player: Player)
		local name = WorldService.cycleTruck(player)
		if name then
			NotifyService.send(player, "Next truck: " .. name .. ". Use the garage to get it.")
		else
			NotifyService.send(player, "You only own the starter pickup so far.")
		end
	end)

	-- Third prompt (G): open the truck parts panel (PartsService does the buying and fitting).
	local parts = Instance.new("ProximityPrompt")
	parts.Name = "PartsPrompt"
	parts.ActionText = "Truck parts"
	parts.ObjectText = "Starter Garage"
	parts.KeyboardKeyCode = Enum.KeyCode.G
	parts.UIOffset = Vector2.new(0, 70)
	parts.HoldDuration = 0.2
	parts.MaxActivationDistance = 12
	parts.RequiresLineOfSight = false
	parts.Parent = pad
	RateLimit.connectPrompt(parts, "WorldService.prompt", function(player: Player)
		require(script.Parent.PartsService).push(player, true)
	end)
end

local function makeYardOffice(position: Vector3, parent: Instance)
	local office = Instance.new("Part")
	office.Name = "YardOffice"
	office.Anchored = true
	office.Size = Vector3.new(8, 6, 6)
	office.Color = Color3.fromRGB(95, 120, 85)
	office.Material = Enum.Material.Concrete
	office.Position = position + Vector3.new(0, 3, 0)
	office.Parent = parent
	addLabel(office, "Yard Office")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Go to my yard"
	prompt.ObjectText = "Yard Office"
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = office
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		PlotService.teleportToYard(player)
	end)

	-- Second prompt (F): buy the next yard expansion. PlotService.expand sends the result toast.
	local expand = Instance.new("ProximityPrompt")
	expand.Name = "ExpandPrompt"
	expand.ActionText = "Expand my yard"
	expand.ObjectText = "Yard Office"
	expand.KeyboardKeyCode = Enum.KeyCode.F
	expand.UIOffset = Vector2.new(0, 70)
	expand.HoldDuration = 0.6
	expand.MaxActivationDistance = 12
	expand.RequiresLineOfSight = false
	expand.Parent = office
	RateLimit.connectPrompt(expand, "WorldService.expand", function(player: Player)
		local ok, reason, price = PlotService.expand(player)
		if not ok then
			if reason == "maxed" then
				NotifyService.send(player, "Your yard is already fully expanded.")
			elseif reason == "insufficient_funds" then
				NotifyService.send(player, string.format("Expanding costs $%d", price or 0))
			else
				NotifyService.send(player, "Your yard is not ready yet.")
			end
		end
	end)
end

local function makeContractBoard(position: Vector3, parent: Instance)
	local board = Instance.new("Part")
	board.Name = "ContractBoard"
	board.Anchored = true
	board.Size = Vector3.new(10, 8, 1.5)
	board.Color = Color3.fromRGB(120, 85, 50)
	board.Material = Enum.Material.Wood
	board.Position = position + Vector3.new(0, 4, 0)
	CollectionService:AddTag(board, Range.BOARD_TAG)
	board.Parent = parent
	addLabel(board, "Contract Board")

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Read contracts"
	prompt.ObjectText = "Contract Board"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	RateLimit.connectPrompt(prompt, "WorldService.prompt", function(player: Player)
		ContractService.open(player)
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
				player:SetAttribute("CarryWeight", CargoService.carriedWeight(data))
				player:SetAttribute("CarryLimit", CargoService.carryLimit(player))
				player:SetAttribute("TruckInReach", TruckStock.nearby(player) ~= nil)
				-- Shop UI state: current tier and which one-off items are owned.
				local tier = require(game:GetService("ReplicatedStorage").Shared.Config.Tiers).of(
					data.unlocks
				)
				player:SetAttribute("Tier", tier)
				player:SetAttribute("TotalEarned", data.stats.totalEarned)
				-- Inventory counts for UI (contract board shows "you have N").
				for materialId in Materials do
					player:SetAttribute(
						"Inv_" .. materialId,
						TruckStock.count(player, data, materialId)
					)
				end
				-- Machines owned (unplaced + placed) drive the scaled shop price on the client.
				for machineId in Machines do
					local count = data.inventory["machine_" .. machineId] or 0
					for _, placed in data.plot.placed do
						if placed.machineId == machineId then
							count += 1
						end
					end
					player:SetAttribute("MachineCount_" .. machineId, count)
				end
				for key, owned in data.unlocks do
					if owned and string.sub(key, 1, 6) == "owned_" then
						player:SetAttribute("Owned_" .. string.sub(key, 7), true)
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

function WorldService.start()
	-- Yard decorations and the trophy shelf (PlotService has already started, so yards exist or are on the way).
	require(script.Parent.DecorService).start()

	local field = Instance.new("Folder")
	field.Name = "WestfieldStarterField"
	field.Parent = Workspace

	makeDealer(Vector3.new(0, 0, -30), field)
	makeShop("IronworksEquipment", "Ironworks Equipment", Vector3.new(-25, 0, -30), field)
	makeShop("CountyTrailerSales", "County Trailer Sales", Vector3.new(25, 0, -30), field)
	makeShop("WestfieldMotors", "Westfield Motors", Vector3.new(50, 0, -30), field)
	makeShop("MillersHardware", "Miller's Hardware", Vector3.new(-50, 0, -30), field)
	makeGarage(Vector3.new(45, 0, 0), field)
	makeYardOffice(Vector3.new(-45, 0, 0), field)
	makeContractBoard(Vector3.new(0, 0, -55), field)
	makeStation("SortingConveyor", 1, Vector3.new(-12, 0, 20), field)
	-- The public Metal Press stations were removed (planner Q1): bundles now need your own press.

	for _, degrees in WRECK_SPOTS do
		local angle = math.rad(degrees)
		local pos = Vector3.new(math.cos(angle) * 105, 0, math.sin(angle) * 105)
		makeSalvage("CarWreck", offRoad(pos), field)
	end

	for i = 1, OBJECT_COUNT do
		local angle = (i / OBJECT_COUNT) * math.pi * 2
		local radius = 45 + (i % 3) * 15
		local pos = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		makeSalvage(SALVAGE_ORDER[(i % #SALVAGE_ORDER) + 1], offRoad(pos), field)
	end

	-- Studio-only dev hook. From the command bar (Server view):
	--   game.ServerStorage.DevGrant:Fire(game.Players:GetPlayers()[1], "MixedScrap", 20)
	-- Not created in live servers.
	if RunService:IsStudio() then
		local devGrant = Instance.new("BindableEvent")
		devGrant.Name = "DevGrant"
		devGrant.Parent = ServerStorage
		devGrant.Event:Connect(function(player: Player, materialId: string, amount: number)
			EconomyService.addMaterial(player, materialId, amount)
		end)
		-- DevTools(player, "strip" | "restore"): hides every Owned_ unlock (so a test runs with bare hands) and gives them back.
		local devTools = Instance.new("BindableEvent")
		devTools.Name = "DevTools"
		devTools.Parent = ServerStorage
		local hiddenTools: { [Player]: { [string]: any } } = {}
		devTools.Event:Connect(function(player: Player, action: string)
			local data = DataService.get(player)
			if not data then
				return
			end
			if action == "strip" and not hiddenTools[player] then
				local saved: { [string]: any } = {}
				for key, value in data.unlocks do
					if string.sub(key, 1, 6) == "Owned_" then
						saved[key] = value
					end
				end
				for key in saved do
					data.unlocks[key] = nil
				end
				hiddenTools[player] = saved
			elseif action == "restore" and hiddenTools[player] then
				for key, value in hiddenTools[player] do
					data.unlocks[key] = value
				end
				hiddenTools[player] = nil
			end
			print("[DevTools]", action, "hidden", if hiddenTools[player] then "yes" else "no")
		end)
		-- DevClearInv(player): sells every material in hands and truck so the next test starts empty (money changes).
		local devClearInv = Instance.new("BindableEvent")
		devClearInv.Name = "DevClearInv"
		devClearInv.Parent = ServerStorage
		devClearInv.Event:Connect(function(player: Player)
			local data = DataService.get(player)
			if not data then
				return
			end
			local ids = {}
			for id in data.inventory do
				table.insert(ids, id)
			end
			for _, id in ids do
				EconomyService.sellAll(player, id)
			end
			print("[DevClearInv] sold", #ids, "material types")
		end)
	end

	if RunService:IsStudio() then
		local devPickup = Instance.new("BindableEvent")
		devPickup.Name = "DevSpawnPickup"
		devPickup.Parent = ServerStorage
		devPickup.Event:Connect(function(player: Player, vehicleId: string?)
			VehicleService.spawnPickup(player, CFrame.new(45, 0, 22), vehicleId)
			CargoService.attachPrompts(player)
		end)
		-- DevVehicles(player, action, a, b): "tier" n (0..5), "money" n, "buy" shopId itemId, "cycle", "info".
		local devVehicles = Instance.new("BindableEvent")
		devVehicles.Name = "DevVehicles"
		devVehicles.Parent = ServerStorage
		devVehicles.Event:Connect(function(player: Player, action: string, a: any, b: any)
			local data = DataService.get(player)
			if not data then
				print("[DevVehicles] no profile yet")
				return
			end
			if action == "tier" then
				for i = 1, 5 do
					data.unlocks["tier_" .. i] = if a >= i then true else nil
				end
			elseif action == "money" then
				data.money = a
			elseif action == "buy" then
				local r = require(script.Parent.ShopService).purchase(player, a, b)
				print("[DevVehicles] buy", b, r.ok, r.reason, "money", data.money)
			elseif action == "cycle" then
				print("[DevVehicles] cycle ->", WorldService.cycleTruck(player))
			elseif action == "info" then
				local v = VehicleService.get(player)
				local m = v and v.model
				print(
					"[DevVehicles] vehicle",
					m and m:GetAttribute("VehicleType"),
					"capacity",
					m and m:GetAttribute("CargoCapacity"),
					"hook",
					m and m.PrimaryPart and m.PrimaryPart:FindFirstChild("TowHook") ~= nil,
					"chassisW",
					m and m.PrimaryPart and m.PrimaryPart.Size.X
				)
			end
		end)
		local devDismantle = Instance.new("BindableEvent")
		devDismantle.Name = "DevDismantle"
		devDismantle.Parent = ServerStorage
		devDismantle.Event:Connect(function(player: Player, object: Model, steps: number)
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			print(
				"[DevDismantle] dist",
				root and math.floor((root.Position - object:GetPivot().Position).Magnitude) or -1,
				"hooked",
				object:GetAttribute("Hooked"),
				"depleted",
				object:GetAttribute("Depleted"),
				"claimedByOther",
				SalvageService.claimedByOther(player, object),
				"tagged",
				game:GetService("CollectionService"):HasTag(object, "Salvage")
			)
			for _ = 1, steps do
				print("[DevDismantle] step ok:", SalvageService.dismantleStep(player, object))
			end
		end)
		local devCargo = Instance.new("BindableEvent")
		devCargo.Name = "DevCargo"
		devCargo.Parent = ServerStorage
		devCargo.Event:Connect(function(player: Player, action: string)
			local amount, reason = (action == "load" and CargoService.load or CargoService.unload)(
				player
			)
			print("[DevCargo]", action, amount, reason)
		end)
		local devYard = Instance.new("BindableEvent")
		devYard.Name = "DevYardTeleport"
		devYard.Parent = ServerStorage
		devYard.Event:Connect(function(player: Player)
			PlotService.teleportToYard(player)
		end)
		local devStation = Instance.new("BindableEvent")
		devStation.Name = "DevPlacedStation"
		devStation.Parent = ServerStorage
		devStation.Event:Connect(function(player: Player, machineId: string, recipeIndex: number)
			MachineService.runStation(player, machineId, recipeIndex)
		end)
		local devPickupMachine = Instance.new("BindableEvent")
		devPickupMachine.Name = "DevPickupMachine"
		devPickupMachine.Parent = ServerStorage
		devPickupMachine.Event:Connect(function(player: Player, machineId: string)
			local data = DataService.get(player)
			for _, placed in data and data.plot.placed or {} do
				if placed.machineId == machineId then
					PlotService.pickup(player, placed)
					return
				end
			end
		end)
		-- DevAway(player): every queued job counts as finished while the player was away (planner item OF).
		local devAway = Instance.new("BindableEvent")
		devAway.Name = "DevAway"
		devAway.Parent = ServerStorage
		devAway.Event:Connect(function(player: Player)
			print("[DevAway] jobs marked finished:", MachineService.devAway(player))
		end)
		-- DevFriends(player, count): fake `count` friends in the server (planner item FR).
		local devFriends = Instance.new("BindableEvent")
		devFriends.Name = "DevFriends"
		devFriends.Parent = ServerStorage
		devFriends.Event:Connect(function(player: Player, count: number)
			require(script.Parent.FriendsService).devFake(player, count)
			print(
				"[DevFriends] multiplier",
				require(script.Parent.FriendsService).multiplier(player)
			)
		end)
		local devHitch = Instance.new("BindableEvent")
		devHitch.Name = "DevHitch"
		devHitch.Parent = ServerStorage
		devHitch.Event:Connect(function(player: Player)
			print("[DevHitch]", VehicleService.toggleHitch(player))
		end)
		local devRelease = Instance.new("BindableEvent")
		devRelease.Name = "DevRelease"
		devRelease.Parent = ServerStorage
		devRelease.Event:Connect(function(player: Player)
			DataService.runBeforeRelease(player)
			print("[DevRelease] ran before-release hooks")
		end)
		local devGarage = Instance.new("BindableEvent")
		devGarage.Name = "DevGarage"
		devGarage.Parent = ServerStorage
		devGarage.Event:Connect(function(player: Player)
			deliverVehicles(player, CFrame.new(45, 0, 24) * CFrame.Angles(0, math.pi, 0))
		end)
		-- DevContracts:Fire(player, "list" | "reroll" | "expire", index?) for contract board tests.
		local devContracts = Instance.new("BindableEvent")
		devContracts.Name = "DevContracts"
		devContracts.Parent = ServerStorage
		devContracts.Event:Connect(function(player: Player, action: string, index: number?)
			if action == "reroll" then
				ContractService.devReroll(player)
			elseif action == "expire" then
				ContractService.devExpire(player, index or 1)
			elseif action == "open" then
				ContractService.open(player)
			elseif action == "grant" then
				local c = ContractService.devList(player)[index or 1]
				if c then
					EconomyService.addMaterial(player, c.material, c.qty)
				end
			end
			local parts = {}
			for i, c in ContractService.devList(player) do
				table.insert(
					parts,
					string.format(
						"#%d %s x%d $%d in %ds",
						i,
						c.material,
						c.qty,
						c.reward,
						c.expiresAt - os.time()
					)
				)
			end
			print("[DevContracts]", action, table.concat(parts, " | "))
		end)
		local devExpand = Instance.new("BindableEvent")
		devExpand.Name = "DevExpandYard"
		devExpand.Parent = ServerStorage
		devExpand.Event:Connect(function(player: Player)
			local ok, reason, price = PlotService.expand(player)
			print("[DevExpandYard]", ok, reason, price)
		end)
		-- DevChain(player, action, a, b, c, d): "place" machineId cx cz rot | "run" uid recipeIndex |
		-- "pickup" uid | "info" | "migrate" (tests v3 -> v4 on a fake old save).
		local devChain = Instance.new("BindableEvent")
		devChain.Name = "DevChain"
		devChain.Parent = ServerStorage
		devChain.Event:Connect(
			function(player: Player, action: string, a: any, b: any, c: any, d: any)
				local data = DataService.get(player)
				if not data then
					return
				end
				if action == "place" then
					data.inventory["machine_" .. a] = (data.inventory["machine_" .. a] or 0) + 1
					print("[DevChain] place", PlotService.place(player, a, b, c, d))
				elseif action == "run" then
					for _, placed in data.plot.placed do
						if placed.uid == a then
							MachineService.runStation(player, placed.machineId, b, placed.uid)
						end
					end
				elseif action == "pickup" then
					for _, placed in data.plot.placed do
						if placed.uid == a then
							PlotService.pickup(player, placed)
							break
						end
					end
				elseif action == "migrate" then
					local old: any = {
						schemaVersion = 3,
						plot = {
							placed = {
								{ machineId = "MetalPress", cx = 0, cz = 0, rot = 0 },
								{ machineId = "SortingConveyor", cx = 4, cz = 0, rot = 0 },
							},
						},
					}
					local result: any = DataService.migrate(old)
					print(
						"[DevChain] migrate",
						result.schemaVersion,
						result.plot.placed[1].uid,
						result.plot.placed[2].uid,
						result.money
					)
				end
				local parts = {}
				for _, placed in data.plot.placed do
					table.insert(
						parts,
						string.format(
							"%d:%s@%d,%d r%d",
							placed.uid,
							placed.machineId,
							placed.cx,
							placed.cz,
							placed.rot
						)
					)
				end
				for _, job in data.pendingJobs do
					table.insert(
						parts,
						string.format(
							"job %s x%d uid=%s in %ds",
							job.output,
							job.qty,
							tostring(job.machineUid),
							job.finishAt - os.time()
						)
					)
				end
				print("[DevChain]", action, table.concat(parts, " | "))
			end
		)
		-- DevMutation(player, mutationId): re-roll the nearest salvage object with that mutation forced
		-- ("none" clears it). Prints the object name and its Mutation attribute.
		local devMutation = Instance.new("BindableEvent")
		devMutation.Name = "DevMutation"
		devMutation.Parent = ServerStorage
		devMutation.Event:Connect(function(player: Player, mutationId: string)
			local root = player.Character
				and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not root then
				return
			end
			local best: Model? = nil
			local bestDist = math.huge
			for _, obj in CollectionService:GetTagged("Salvage") do
				if obj:IsA("Model") and obj:GetAttribute("SalvageType") ~= "NightWreck" then
					local d = (obj:GetPivot().Position - root.Position).Magnitude
					if d < bestDist then
						bestDist, best = d, obj
					end
				end
			end
			if best then
				SalvageService.applyMutation(
					best,
					if mutationId == "none" then "_none" else mutationId
				)
				print("[DevMutation]", best:GetFullName(), best:GetAttribute("Mutation"), bestDist)
			end
		end)

		-- DevCodex(player, action, id): "force" id (next final dismantle also drops that rare material) |
		-- "discover" id | "info" | "reset" (clears codex flags).
		local devCodex = Instance.new("BindableEvent")
		devCodex.Name = "DevCodex"
		devCodex.Parent = ServerStorage
		devCodex.Event:Connect(function(player: Player, action: string, id: string?)
			local data = DataService.get(player)
			if not data then
				return
			end
			if action == "force" then
				SalvageService.devForceRare = id
			elseif action == "discover" and id then
				print("[DevCodex] discover", id, CodexService.discover(player, id))
			elseif action == "reset" then
				for key in data.discoveries do
					if string.sub(key, 1, 6) == "codex_" then
						data.discoveries[key] = nil
					end
				end
				CodexService.pushState(player)
			end
			local keys = {}
			for key in data.discoveries do
				if string.sub(key, 1, 6) == "codex_" then
					table.insert(keys, key)
				end
			end
			table.sort(keys)
			print("[DevCodex]", action, "money", data.money, table.concat(keys, ","))
		end)
		-- DevWeather(stateId, seconds): force a weather state; it returns to Clear afterwards.
		local devWeather = Instance.new("BindableEvent")
		devWeather.Name = "DevWeather"
		devWeather.Parent = ServerStorage
		devWeather.Event:Connect(function(stateId: string, seconds: number?)
			WeatherService.set(stateId, seconds, "Clear")
			local slab = Workspace:FindFirstChild("MudPatches")
				and Workspace.MudPatches:FindFirstChild("Mud_South Pond")
			print(
				"[DevWeather]",
				WeatherService.get(),
				"MudScale",
				Workspace:GetAttribute("MudScale"),
				"slab",
				slab and slab.Size
			)
		end)
		-- DevBundle(player, action, a, b): "deliver" material qty | "carry" | "load" (first crate) |
		-- "timeout" seconds | "info".
		local devBundle = Instance.new("BindableEvent")
		devBundle.Name = "DevBundle"
		devBundle.Parent = ServerStorage
		devBundle.Event:Connect(function(player: Player, action: string, a: any, b: any)
			local data = DataService.get(player)
			if not data then
				return
			end
			local crates = BundleService.devCrates(player)
			if action == "deliver" then
				BundleService.deliver(player, a, b)
			elseif action == "carry" then
				print("[DevBundle] carry", crates[1] and BundleService.carry(player, crates[1]))
			elseif action == "load" then
				print("[DevBundle] load", crates[1] and BundleService.loadTruck(player, crates[1]))
			elseif action == "timeout" then
				BundleService.timeoutOverride = a
			end
			local active, waiting = BundleService.devInfo(player)
			print(
				"[DevBundle]",
				action,
				"crates",
				active,
				"queued",
				waiting,
				"inv steel",
				data.inventory.SteelBundle,
				"copper",
				data.inventory.CopperBundle
			)
		end)
		local devBarn = Instance.new("BindableEvent")
		devBarn.Name = "DevBarn"
		devBarn.Parent = ServerStorage
		devBarn.Event:Connect(function(player: Player, action: string)
			local data = DataService.get(player)
			if action == "teleport" then
				local at = BarnService.getSpot()
				if at and player.Character then
					pcall(function() -- C78: tell the move guard this is a server move
						require(script.Parent.MoveGuardService).graceChar(player.Character)
					end)
					player.Character:PivotTo(CFrame.new(at + Vector3.new(0, 4, 11)))
				end
			elseif action == "restore" then
				BarnService.restore(player)
			elseif action == "sell" then
				BarnService.sell(player)
			elseif action == "display" then
				BarnService.display(player)
			elseif action == "reset" then
				BarnService.devReset(player)
			end
			if data then
				print(
					"[DevBarn]",
					action,
					"spot",
					BarnService.getSpot(),
					"money",
					data.money,
					"found",
					data.discoveries.barn_found,
					"stages",
					data.discoveries.classic_stage_1,
					data.discoveries.classic_stage_2,
					data.discoveries.classic_stage_3,
					"displayed",
					data.discoveries.classic_displayed,
					"classicAt",
					data.stats.classicAt
				)
			end
		end)
		local devTrailer = Instance.new("BindableEvent")
		devTrailer.Name = "DevSpawnTrailer"
		devTrailer.Parent = ServerStorage
		devTrailer.Event:Connect(function(player: Player)
			VehicleService.spawnTrailer(player)
		end)
		local devDrive = Instance.new("BindableEvent")
		devDrive.Name = "DevDrive"
		devDrive.Parent = ServerStorage
		devDrive.Event:Connect(
			function(player: Player, throttle: number, steer: number, seconds: number)
				VehicleService.devDrive(player, throttle, steer, seconds)
			end
		)
	end

	Players.PlayerAdded:Connect(setupStats)
	for _, player in Players:GetPlayers() do
		setupStats(player)
	end
end

return WorldService
