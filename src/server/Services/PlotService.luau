--!strict
-- PlotService: personal yards. Each player claims one plot slot when their profile loads. They place
-- owned machines on a 4-stud grid; the server validates ownership, bounds, overlap and rotation.
-- Placed machines are saved in PlayerData.plot.placed and rebuilt when the player rejoins.
-- Gray-box: the pad, grid lines and machines are plain Parts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Machines = require(ReplicatedStorage.Shared.Config.Machines)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)
local Chain = require(ReplicatedStorage.Shared.Config.Chain)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local MachineService = require(script.Parent.MachineService)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Validate = require(script.Parent.Parent.Util.Validate)

local PlotService = {}

-- Set by BuildService: true when a machine on these cells would cut into a building piece.
PlotService.blocksMachine = nil :: ((Player, any) -> boolean)?

type PlotState = {
	slot: number,
	model: Model,
	origin: Vector3,
	cells: number,
	machineModels: { [Types.PlacedMachine]: Model },
}

local function expansionCount(data: Types.PlayerData): number
	local n = 0
	for i = 1, Yard.MAX_EXPANSIONS do
		if data.unlocks["yard_expand_" .. i] then
			n = i
		end
	end
	return n
end

local plots: { [Player]: PlotState } = {}
local slotTaken: { [number]: boolean } = {}

local MACHINE_HEIGHT = 5

local function addLabel(part: BasePart, text: string, lift: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(170, 30)
	gui.StudsOffset = Vector3.new(0, lift, 0)
	gui.MaxDistance = 42 -- far enough to read from the yard, near enough that neighbours don't stack up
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

local function unplacedCounts(data: Types.PlayerData): { [string]: number }
	local out = {}
	for machineId in Machines do
		local n = data.inventory["machine_" .. machineId] or 0
		if n > 0 then
			out[machineId] = n
		end
	end
	return out
end

function PlotService.sendState(player: Player)
	local data = DataService.get(player)
	if data then
		Remotes.get("YardState"):FireClient(player, { unplaced = unplacedCounts(data) })
	end
end

local function occupied(data: Types.PlayerData, ignore: Types.PlacedMachine?): { [string]: boolean }
	local cells = {}
	for _, placed in data.plot.placed do
		if placed ~= ignore then
			local def = Machines[placed.machineId]
			if def then
				local w, d = Yard.footprint(def.footprint, placed.rot)
				for x = placed.cx, placed.cx + w - 1 do
					for z = placed.cz, placed.cz + d - 1 do
						cells[x .. "," .. z] = true
					end
				end
			end
		end
	end
	return cells
end

local function buildMachineModel(player: Player, state: PlotState, placed: Types.PlacedMachine)
	local def = Machines[placed.machineId]
	if not def then
		return
	end
	local w, d = Yard.footprint(def.footprint, placed.rot)
	local center = Yard.cellCenter(state.origin, placed.cx, placed.cz, w, d)
	-- The Dismantle Bay is a low pad so a towed wreck sits at ground level on it.
	local flat = def.flat == true
	local height = if flat then 0.4 else MACHINE_HEIGHT

	local part = Instance.new("Part")
	part.Name = "Placed_" .. placed.machineId
	part.Anchored = true
	part.Size = Vector3.new(w * Yard.CELL - 0.4, height, d * Yard.CELL - 0.4)
	part.Position = center + Vector3.new(0, height / 2 + 0.2, 0)
	part.Color = Color3.fromRGB(200, 120, 40)
	part.Material = Enum.Material.DiamondPlate
	part:SetAttribute("MachineId", placed.machineId)
	part:SetAttribute("OwnerUserId", player.UserId)
	part:SetAttribute("MachineUid", placed.uid)
	part:SetAttribute("Cx", placed.cx)
	part:SetAttribute("Cz", placed.cz)
	part:SetAttribute("W", w)
	part:SetAttribute("D", d)
	if placed.machineId == "DismantleBay" then
		game:GetService("CollectionService"):AddTag(part, "DismantleBay")
		part.Color = Color3.fromRGB(230, 190, 40)
	elseif placed.machineId == "Shredder" then
		game:GetService("CollectionService"):AddTag(part, "Shredder") -- ShredService adds its prompt
		part.Color = Color3.fromRGB(120, 130, 145)
	elseif placed.machineId == "Crusher" then
		game:GetService("CollectionService"):AddTag(part, "CarCrusher") -- CrushService adds its prompt
		part.Color = Color3.fromRGB(170, 70, 60)
	elseif placed.machineId == "RestorationBench" then
		game:GetService("CollectionService"):AddTag(part, "RestorationBench") -- RestoreService adds its prompts
		part.Color = Color3.fromRGB(70, 110, 170)
	end
	addLabel(part, def.displayName, height / 2 + 1.5)

	local statusGui = Instance.new("BillboardGui")
	statusGui.Name = "Status"
	statusGui.Size = UDim2.fromOffset(150, 26)
	statusGui.StudsOffset = Vector3.new(0, height / 2 + 4, 0)
	statusGui.MaxDistance = 30
	statusGui.Parent = part
	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "Label"
	statusLabel.Size = UDim2.fromScale(1, 1)
	statusLabel.BackgroundTransparency = 0.5
	statusLabel.BackgroundColor3 = Color3.new(0, 0, 0)
	statusLabel.TextColor3 = Color3.fromRGB(150, 255, 150)
	statusLabel.TextScaled = true
	statusLabel.Text = "Idle"
	statusLabel.Parent = statusGui

	local model = Instance.new("Model")
	model.Name = "Machine_" .. placed.machineId
	part.Parent = model
	model.PrimaryPart = part

	-- Visual state: a spinning fan blade and a status lamp on top (animated by the status loop).
	local fan = Instance.new("Part")
	fan.Name = "Fan"
	fan.Anchored = true
	fan.CanCollide = false
	fan.Size = Vector3.new(math.min(w, d) * Yard.CELL * 0.6, 0.3, 0.7)
	fan.Color = Color3.fromRGB(60, 60, 66)
	fan.Material = Enum.Material.Metal
	fan.CFrame = CFrame.new(part.Position + Vector3.new(0, height / 2 + 0.4, 0))
	fan.Parent = model
	local lamp = Instance.new("Part")
	lamp.Name = "Lamp"
	lamp.Shape = Enum.PartType.Ball
	lamp.Anchored = true
	lamp.CanCollide = false
	lamp.Size = Vector3.new(1.6, 1.6, 1.6)
	lamp.Color = Color3.fromRGB(70, 150, 70)
	lamp.Material = Enum.Material.SmoothPlastic
	lamp.Position = part.Position + Vector3.new(0, height / 2 + 1.6, 0)
	lamp.Parent = model
	local lampLight = Instance.new("PointLight")
	lampLight.Range = 14
	lampLight.Brightness = 2
	lampLight.Color = Color3.fromRGB(255, 200, 90)
	lampLight.Enabled = false
	lampLight.Parent = lamp

	model.Parent = state.model
	state.machineModels[placed] = model

	-- One prompt per recipe (E / G), offset so they do not overlap, plus a held pick-up (H).
	local keys = { Enum.KeyCode.E, Enum.KeyCode.G }
	-- The prompts sit at the middle, and a conveyor is 24 studs long: reach from either end, not only the sides.
	local reach = math.max(10, math.max(part.Size.X, part.Size.Z) / 2 + 6)
	for index, recipe in def.recipes do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "Recipe" .. index
		prompt.ActionText = "Process"
		prompt.ObjectText = string.format(
			"%s -> %s",
			Materials[recipe.input].displayName,
			Materials[recipe.output].displayName
		)
		prompt.KeyboardKeyCode = keys[index] or Enum.KeyCode.E
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = reach
		prompt.RequiresLineOfSight = false
		prompt.UIOffset = Vector2.new(0, (index - 1) * 70)
		prompt.Parent = part
		RateLimit.connectPrompt(prompt, "PlotService.prompt", function(who: Player)
			if who ~= player then
				NotifyService.send(who, "That's not your machine.")
				return
			end
			MachineService.runStation(who, placed.machineId, index, placed.uid)
		end)
	end

	local pickup = Instance.new("ProximityPrompt")
	pickup.Name = "PickUp"
	pickup.ActionText = "Pick up"
	pickup.ObjectText = def.displayName
	pickup.KeyboardKeyCode = Enum.KeyCode.H
	pickup.HoldDuration = 1.2
	pickup.MaxActivationDistance = reach
	pickup.RequiresLineOfSight = false
	-- The Shredder and Crusher have their own prompt on the first row even though they have no recipes.
	local own = placed.machineId == "Shredder" or placed.machineId == "Crusher"
	local rows = if placed.machineId == "RestorationBench"
		then 3 -- main and cancel prompts
		elseif own then 1
		else #def.recipes
	pickup.UIOffset = Vector2.new(0, rows * 70)
	pickup.Parent = part
	RateLimit.connectPrompt(pickup, "PlotService.pickup", function(who: Player)
		if who ~= player then
			NotifyService.send(who, "That's not your machine.")
			return
		end
		PlotService.pickup(who, placed)
	end)
end

-- Validates and performs a placement. Returns true, or false + reason.
function PlotService.place(
	player: Player,
	machineId: unknown,
	cx: unknown,
	cz: unknown,
	rot: unknown
): (boolean, string?)
	if
		typeof(machineId) ~= "string"
		or typeof(cx) ~= "number"
		or typeof(cz) ~= "number"
		or typeof(rot) ~= "number"
	then
		return false, "bad_args"
	end
	local def = Machines[machineId]
	local state = plots[player]
	local data = DataService.get(player)
	if not def or not state or not data then
		return false, "no_plot"
	end
	if
		cx ~= math.floor(cx)
		or cz ~= math.floor(cz)
		or rot ~= math.floor(rot)
		or rot < 0
		or rot > 3
	then
		return false, "bad_args"
	end
	if (data.inventory["machine_" .. machineId] or 0) < 1 then
		return false, "not_owned"
	end
	local w, d = Yard.footprint(def.footprint, rot)
	if cx < 0 or cz < 0 or cx + w > state.cells or cz + d > state.cells then
		return false, "out_of_bounds"
	end
	local taken = occupied(data, nil)
	for x = cx, cx + w - 1 do
		for z = cz, cz + d - 1 do
			if taken[x .. "," .. z] then
				return false, "overlap"
			end
		end
	end

	local flat = def.flat == true
	local rect = { cx = cx, cz = cz, w = w, d = d, flat = flat }
	if PlotService.blocksMachine and PlotService.blocksMachine(player, rect) then
		return false, "overlap"
	end

	local count = data.inventory["machine_" .. machineId] - 1
	data.inventory["machine_" .. machineId] = if count > 0 then count else nil
	local placed: Types.PlacedMachine = {
		uid = Types.nextUid(data.plot.placed),
		machineId = machineId,
		cx = cx,
		cz = cz,
		rot = rot,
	}
	table.insert(data.plot.placed, placed)
	DataService.markDirty(player)
	buildMachineModel(player, state, placed)
	PlotService.refreshLinks(player)
	PlotService.sendState(player)
	if machineId == "SortingConveyor" then
		ObjectiveService.report(player, "place_machine")
	end
	return true, nil
end

function PlotService.pickup(player: Player, placed: Types.PlacedMachine)
	local state = plots[player]
	local data = DataService.get(player)
	if not state or not data then
		return
	end
	local index = table.find(data.plot.placed, placed)
	if not index then
		return
	end
	table.remove(data.plot.placed, index)
	data.inventory["machine_" .. placed.machineId] = (
		data.inventory["machine_" .. placed.machineId] or 0
	) + 1
	DataService.markDirty(player)
	local model = state.machineModels[placed]
	if model then
		model:Destroy()
	end
	state.machineModels[placed] = nil
	PlotService.refreshLinks(player)
	PlotService.sendState(player)
	NotifyService.send(player, "Machine returned to your inventory.")
end

-- Builds (or rebuilds after an expansion) the pad, its label and the grid lines for `cells` cells.
local function buildPad(model: Model, origin: Vector3, cells: number, player: Player)
	for _, child in model:GetChildren() do
		if child.Name == "Pad" or child.Name == "GridX" or child.Name == "GridZ" then
			child:Destroy()
		end
	end
	model:SetAttribute("Cells", cells)
	local size = cells * Yard.CELL

	local pad = Instance.new("Part")
	pad.Name = "Pad"
	pad.Anchored = true
	pad.Size = Vector3.new(size, 0.4, size)
	pad.Position = origin + Vector3.new(size / 2, 0.2, size / 2)
	pad.Color = Color3.fromRGB(95, 120, 85)
	pad.Material = Enum.Material.Grass
	pad.Parent = model
	addLabel(pad, player.DisplayName .. "'s Yard", 6)

	-- Grid lines: thin Parts every cell, just above the pad.
	for i = 0, cells do
		local offset = i * Yard.CELL
		local lineX = Instance.new("Part")
		lineX.Name = "GridX"
		lineX.Anchored = true
		lineX.CanCollide = false
		lineX.Size = Vector3.new(0.15, 0.05, size)
		lineX.Color = Color3.fromRGB(235, 235, 235)
		lineX.Position = origin + Vector3.new(offset, 0.42, size / 2)
		lineX.Parent = model
		local lineZ = lineX:Clone()
		lineZ.Name = "GridZ"
		lineZ.Size = Vector3.new(size, 0.05, 0.15)
		lineZ.Position = origin + Vector3.new(size / 2, 0.42, offset)
		lineZ.Parent = model
	end
end

local function buildPlotModel(player: Player, slot: number, cells: number): PlotState
	local origin = Yard.slotOrigin(slot)

	local model = Instance.new("Model")
	model.Name = "Yard_" .. player.UserId
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("Slot", slot)
	model:SetAttribute("Origin", origin)
	buildPad(model, origin, cells, player)

	model.Parent = Workspace
	return { slot = slot, model = model, origin = origin, cells = cells, machineModels = {} }
end

-- Buys the next yard expansion with money. Returns ok, reason, price (price for insufficient_funds).
function PlotService.expand(player: Player): (boolean, string?, number?)
	local state = plots[player]
	local data = DataService.get(player)
	if not state or not data then
		return false, "no_plot", nil
	end
	local n = expansionCount(data)
	if n >= Yard.MAX_EXPANSIONS then
		return false, "maxed", nil
	end
	local price = Yard.EXPANSION_PRICES[n + 1]
	if data.money < price then
		return false, "insufficient_funds", price
	end
	Ledger.sink(player, "plot", price)
	data.unlocks["yard_expand_" .. (n + 1)] = true
	DataService.markDirty(player)
	state.cells = Yard.cellsFor(n + 1)
	buildPad(state.model, state.origin, state.cells, player)
	-- Decoration spots move with the yard edge (lazy require: DecorService needs PlotService loaded first).
	require(script.Parent.DecorService).refresh(player)
	NotifyService.send(
		player,
		string.format("Yard expanded to %dx%d cells for $%d", state.cells, state.cells, price)
	)
	return true, nil, price
end

-- Rebuilds the small arrows between linked machines (A feeds B) at their shared edge.
function PlotService.refreshLinks(player: Player)
	local state = plots[player]
	local data = DataService.get(player)
	if not state or not data then
		return
	end
	local old = state.model:FindFirstChild("Links")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Links"
	local placedList = data.plot.placed
	for _, a in placedList do
		for _, b in placedList do
			if Chain.feeds(a, b) then
				local gx, gz = Chain.sharedEdge(a, b)
				if gx and gz then
					local at = state.origin + Vector3.new(gx * Yard.CELL, 0.7, gz * Yard.CELL)
					local ac = Yard.cellCenter(
						state.origin,
						a.cx,
						a.cz,
						Yard.footprint(Machines[a.machineId].footprint, a.rot)
					)
					local bc = Yard.cellCenter(
						state.origin,
						b.cx,
						b.cz,
						Yard.footprint(Machines[b.machineId].footprint, b.rot)
					)
					local dir = Vector3.new(bc.X - ac.X, 0, bc.Z - ac.Z)
					-- Arrow points along the dominant axis from A to B.
					if math.abs(dir.X) > math.abs(dir.Z) then
						dir = Vector3.new(math.sign(dir.X), 0, 0)
					else
						dir = Vector3.new(0, 0, math.sign(dir.Z))
					end
					local arrow = Instance.new("Part")
					arrow.Name = "LinkArrow"
					arrow.Anchored = true
					arrow.CanCollide = false
					arrow.Material = Enum.Material.Neon
					arrow.Color = Color3.fromRGB(255, 225, 80)
					arrow.Size = Vector3.new(0.8, 0.3, 3)
					arrow.CFrame = CFrame.lookAt(at, at + dir)
					arrow.Parent = folder
					local head = arrow:Clone()
					head.Name = "LinkArrowHead"
					head.Size = Vector3.new(1.6, 0.3, 1.6)
					head.CFrame = CFrame.lookAt(at + dir * 1.8, at + dir * 2.8)
						* CFrame.Angles(0, math.rad(45), 0)
					head.Parent = folder
				end
			end
		end
	end
	folder.Parent = state.model
end

-- Shows (or removes) the decorative restored classic in the yard when discoveries.classic_displayed is set.
function PlotService.refreshDisplay(player: Player)
	local state = plots[player]
	local data = DataService.get(player)
	if not state or not data then
		return
	end
	local old = state.model:FindFirstChild("ClassicDisplay")
	if old then
		old:Destroy()
	end
	if not data.discoveries["classic_displayed"] then
		return
	end
	local size = state.cells * Yard.CELL
	local base = state.origin + Vector3.new(size / 2, 0.4, -8)
	local car = Instance.new("Model")
	car.Name = "ClassicDisplay"
	local function piece(
		name: string,
		s: Vector3,
		offset: Vector3,
		color: Color3,
		shape: Enum.PartType?
	)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.Size = s
		p.Position = base + offset
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.Parent = car
	end
	local red = Color3.fromRGB(170, 30, 35)
	piece("Body", Vector3.new(6, 1.6, 12), Vector3.new(0, 2.2, 0), red)
	piece("Cab", Vector3.new(5, 2.2, 5), Vector3.new(0, 4.1, -1), Color3.fromRGB(200, 205, 210))
	for _, o in
		{
			Vector3.new(-3.4, 1.5, -4),
			Vector3.new(3.4, 1.5, -4),
			Vector3.new(-3.4, 1.5, 4),
			Vector3.new(3.4, 1.5, 4),
		}
	do
		piece(
			"Wheel",
			Vector3.new(1.2, 3, 3),
			o,
			Color3.fromRGB(30, 30, 32),
			Enum.PartType.Cylinder
		)
	end
	car:SetAttribute("Classic", true)
	car.PrimaryPart = car:FindFirstChild("Body") :: BasePart
	car.Parent = state.model
end

local function claim(player: Player)
	if plots[player] then
		return
	end
	local slot: number? = nil
	for i = 1, Yard.SLOT_COUNT do
		if not slotTaken[i] then
			slot = i
			break
		end
	end
	if not slot then
		NotifyService.send(player, "All yard plots are taken on this server.")
		return
	end
	slotTaken[slot] = true
	local data = DataService.get(player)
	local cells = Yard.cellsFor(if data then expansionCount(data) else 0)
	local state = buildPlotModel(player, slot, cells)
	plots[player] = state

	if data then
		for _, placed in data.plot.placed do
			buildMachineModel(player, state, placed)
		end
	end
	PlotService.refreshDisplay(player)
	PlotService.refreshLinks(player)
	PlotService.claimed:Fire(player)
	PlotService.sendState(player)
	NotifyService.send(player, "Your yard is ready. Use the Yard Office to travel there.")
end

local function release(player: Player)
	local state = plots[player]
	if not state then
		return
	end
	state.model:Destroy()
	slotTaken[state.slot] = nil
	plots[player] = nil
end

function PlotService.teleportToYard(player: Player)
	local state = plots[player]
	local character = player.Character
	if not state or not character then
		NotifyService.send(player, "Your yard is not ready yet.")
		return
	end
	-- Moving a seated character moves the whole truck with it, load and tow included.
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then
		NotifyService.send(player, "Get out of your seat first.")
		return
	end
	local size = state.cells * Yard.CELL
	character:PivotTo(CFrame.new(state.origin + Vector3.new(size / 2, 5, size + 4)))
end

-- Fires (player) after a yard is built, so other services can add their own yard pieces.
PlotService.claimed = Instance.new("BindableEvent")

function PlotService.get(player: Player): PlotState?
	return plots[player]
end

function PlotService.start()
	local function onAdded(player: Player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(0.25)
			end
			if player.Parent then
				claim(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
	Players.PlayerRemoving:Connect(release)

	-- Once a second, refresh each placed machine's status label from the owner's job attribute.
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.time()
			for player, state in plots do
				for placed, model in state.machineModels do
					local part = model.PrimaryPart
					local gui = part and part:FindFirstChild("Status")
					local label = gui and gui:FindFirstChild("Label")
					if label and label:IsA("TextLabel") then
						local endsAt = player:GetAttribute("JobU_" .. placed.uid)
						local working = typeof(endsAt) == "number" and endsAt > now
						if working then
							label.Text = string.format("Working %ds", endsAt - now)
							label.TextColor3 = Color3.fromRGB(255, 220, 120)
						else
							label.Text = "Idle"
							label.TextColor3 = Color3.fromRGB(150, 255, 150)
						end
						model:SetAttribute("Working", working)
						local lamp = model:FindFirstChild("Lamp")
						if lamp and lamp:IsA("BasePart") then
							lamp.Color = if working
								then Color3.fromRGB(255, 190, 60)
								else Color3.fromRGB(70, 150, 70)
							lamp.Material = if working
								then Enum.Material.Neon
								else Enum.Material.SmoothPlastic
							local light = lamp:FindFirstChildOfClass("PointLight")
							if light then
								light.Enabled = working
							end
						end
					end
				end
			end
		end
	end)

	-- Fan blades spin while their machine is working (about 7 updates a second, anchored parts).
	task.spawn(function()
		while true do
			task.wait(0.15)
			for _, state in plots do
				for _, model in state.machineModels do
					if model:GetAttribute("Working") == true then
						local fan = model:FindFirstChild("Fan")
						if fan and fan:IsA("BasePart") then
							fan.CFrame *= CFrame.Angles(0, math.rad(40), 0)
						end
					end
				end
			end
		end
	end)

	Remotes.get("PlaceMachine").OnServerEvent:Connect(
		function(
			player: Player,
			machineId: unknown,
			cx: unknown,
			cz: unknown,
			rot: unknown,
			requestId: unknown
		)
			if not RateLimit.allow(player, "PlaceMachine") then
				return
			end
			local request = Validate.number(requestId, 1, 2147483647, true)
			if not request then
				return
			end
			local id = Validate.key(machineId, Machines)
			local x = Validate.number(cx, 0, 64, true)
			local z = Validate.number(cz, 0, 64, true)
			local r = Validate.number(rot, 0, 3, true)
			if not (id and x and z and r) then
				Remotes.get("PlaceMachineResult"):FireClient(player, request, false)
				return
			end
			local ok, reason = PlotService.place(player, id, x, z, r)
			Remotes.get("PlaceMachineResult"):FireClient(player, request, ok)
			if not ok then
				local text = ({
					bad_args = "Invalid placement",
					no_plot = "Your yard is not ready yet",
					not_owned = "You don't have that machine",
					out_of_bounds = "That doesn't fit inside your yard",
					overlap = "Something is already there",
				})[reason or ""] or "Can't place that"
				NotifyService.send(player, text)
			end
		end
	)
	Remotes.get("RequestYard").OnServerEvent:Connect(function(player: Player)
		if not RateLimit.allow(player, "RequestYard") then
			return
		end
		PlotService.sendState(player)
	end)
end

return PlotService
