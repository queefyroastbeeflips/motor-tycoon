--!strict
-- BuildService (BUILD_QUEUE_V2 V2-9, first slice): the owner places and removes building pieces on their own yard.
-- Pieces cost materials from hands and the nearby truck, and removing one gives all of them back. Each piece is one
-- number in data.plot.pieces (Config/Build). Owner only (Q41). Off unless Flags.building: nothing is built and no
-- request is accepted, and saved pieces are left alone.
-- NOT built yet: the Workshop station, door, garage door, window, ramp, lamp, sign, display shelf, paint, rust tint.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Build = require(ReplicatedStorage.Shared.Config.Build)
local Machines = require(ReplicatedStorage.Shared.Config.Machines)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local CargoService = require(script.Parent.CargoService)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local TruckStock = require(script.Parent.TruckStock)

local BuildService = {}

local FOLDER = "Pieces"
local REACH = 24 -- studs outside the yard from which its owner may still build
local SYNC_SECONDS = 1

local LOOK: { [string]: { color: { number }, material: string } } = {
	wall = { color = { 130, 136, 145 }, material = "Metal" },
	corner = { color = { 130, 136, 145 }, material = "Metal" },
	floor = { color = { 105, 108, 114 }, material = "DiamondPlate" },
	roof = { color = { 120, 80, 62 }, material = "CorrodedMetal" },
	fence = { color = { 150, 110, 80 }, material = "CorrodedMetal" },
}

function BuildService.active(): boolean
	return Flags.enabled("building")
end

local function costText(cost: { [string]: number }): string
	local out = {}
	for materialId, qty in cost do
		table.insert(out, qty .. " " .. Materials[materialId].displayName)
	end
	table.sort(out)
	return table.concat(out, " + ")
end

local function folderOf(player: Player): Instance?
	local plot = PlotService.get(player)
	return plot and plot.model:FindFirstChild(FOLDER)
end

local function addModel(folder: Instance, origin: Vector3, n: number, piece: Build.Piece)
	local look = LOOK[piece.id]
	local model = Instance.new("Model")
	model.Name = tostring(n)
	model:SetAttribute("Code", n)
	for _, box in Build.boxes(piece) do
		local part = Instance.new("Part")
		part.Name = "Piece"
		part.Anchored = true
		part.Size = Vector3.new(box.size[1], box.size[2], box.size[3])
		part.Position = origin + Vector3.new(box.at[1], box.at[2], box.at[3])
		part.Color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
		part.Material = (Enum.Material :: any)[look.material]
		part.Parent = model
	end
	model.Parent = folder
end

-- Shows or hides a player's pieces to match the flag. Safe to call often.
function BuildService.sync(player: Player)
	local plot = PlotService.get(player)
	local data = DataService.get(player)
	if not plot or not data then
		return
	end
	local on = BuildService.active()
	player:SetAttribute("BuildOn", on)
	local folder = plot.model:FindFirstChild(FOLDER)
	if not on then
		if folder then
			folder:Destroy()
		end
		return
	end
	if folder then
		return
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	for _, n in data.plot.pieces do
		local piece = Build.decode(n)
		if piece then
			addModel(made, plot.origin, n, piece)
		end
	end
	made.Parent = plot.model
end

local function nearYard(player: Player, origin: Vector3, cells: number): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return false
	end
	local at = root.Position
	local size = cells * Yard.CELL
	return at.X >= origin.X - REACH
		and at.X <= origin.X + size + REACH
		and at.Z >= origin.Z - REACH
		and at.Z <= origin.Z + size + REACH
end

local function takenSlots(pieces: { number }): { [string]: boolean }
	local taken = {}
	for _, n in pieces do
		local piece = Build.decode(n)
		if piece then
			for _, slot in Build.slots(piece) do
				taken[slot] = true
			end
		end
	end
	return taken
end

-- Returns true, or false and a message for the player.
function BuildService.place(
	player: Player,
	pieceId: unknown,
	x: unknown,
	z: unknown,
	y: unknown,
	r: unknown
): (boolean, string?)
	local def = if typeof(pieceId) == "string" then Build.byId[pieceId] else nil
	if
		not BuildService.active()
		or not def
		or typeof(x) ~= "number"
		or typeof(z) ~= "number"
		or typeof(y) ~= "number"
		or typeof(r) ~= "number"
	then
		return false, "Can't build that."
	end
	local plot = PlotService.get(player)
	local data = DataService.get(player)
	if not plot or not data then
		return false, "Your yard is not ready yet."
	end
	local piece: Build.Piece = { id = def.id, x = x, z = z, y = y, r = r }
	if not Build.fits(piece, plot.cells) then
		return false, "That doesn't fit inside your yard."
	end
	if not nearYard(player, plot.origin, plot.cells) then
		return false, "Go to your yard to build."
	end
	if #data.plot.pieces >= Build.CAP then
		return false, string.format("Your yard is full (%d pieces).", Build.CAP)
	end
	local taken = takenSlots(data.plot.pieces)
	for _, slot in Build.slots(piece) do
		if taken[slot] then
			return false, "Something is already there."
		end
	end
	for _, placed in data.plot.placed do
		local machine = Machines[placed.machineId]
		if machine then
			local w, d = Yard.footprint(machine.footprint, placed.rot)
			local flat = placed.machineId == "DismantleBay" or placed.machineId == "Crusher"
			local rect = { cx = placed.cx, cz = placed.cz, w = w, d = d, flat = flat }
			if Build.hitsMachine(piece, rect) then
				return false, "A machine is in the way."
			end
		end
	end
	for materialId, qty in def.cost do
		if TruckStock.count(player, data, materialId) < qty then
			return false, "You need " .. costText(def.cost) .. " with you."
		end
	end

	-- Everything was checked above and nothing below yields.
	for materialId, qty in def.cost do
		TruckStock.take(player, data, materialId, qty)
	end
	local n = Build.encode(piece)
	table.insert(data.plot.pieces, n)
	DataService.markDirty(player)
	local folder = folderOf(player)
	if folder then
		addModel(folder, plot.origin, n, piece)
	else
		BuildService.sync(player)
	end
	return true, nil
end

-- Removes one piece by its saved number and gives the materials back, to hands or the nearby truck.
function BuildService.remove(player: Player, code: unknown): (boolean, string?)
	local plot = PlotService.get(player)
	local data = DataService.get(player)
	if not BuildService.active() or not plot or not data or typeof(code) ~= "number" then
		return false, "Can't remove that."
	end
	local piece = Build.decode(code)
	if not piece or not table.find(data.plot.pieces, code) then
		return false, "Can't remove that."
	end
	if not nearYard(player, plot.origin, plot.cells) then
		return false, "Go to your yard to build."
	end
	-- All or nothing: with no room for the materials the piece stays (CargoService says why).
	if not CargoService.placeRewards(player, table.clone(Build.byId[piece.id].cost)) then
		return false, nil
	end
	local index = table.find(data.plot.pieces, code)
	if index then
		table.remove(data.plot.pieces, index)
	end
	DataService.markDirty(player)
	local folder = folderOf(player)
	local model = folder and folder:FindFirstChild(tostring(code))
	if model then
		model:Destroy()
	end
	return true, nil
end

-- True when a machine of this size at (cx, cz) would cut into a piece.
local function blocksMachine(player: Player, rect: Build.Rect): boolean
	local data = DataService.get(player)
	if not BuildService.active() or not data then
		return false
	end
	for _, n in data.plot.pieces do
		local piece = Build.decode(n)
		if piece and Build.hitsMachine(piece, rect) then
			return true
		end
	end
	return false
end

local function devHook()
	-- DevBuild(player, "place", id, x, z, y, r) | ("remove", code) | ("fill", count) | ("clear") | ("info")
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevBuild"
	hook.Parent = game:GetService("ServerStorage")
	hook.Event:Connect(function(player: Player, action: unknown, ...: any)
		local data = DataService.get(player)
		if not data then
			return
		end
		if action == "place" then
			local id, x, z, y, r = ...
			print("[DevBuild] place", BuildService.place(player, id, x, z, y, r))
		elseif action == "remove" then
			print("[DevBuild] remove", BuildService.remove(player, (...)))
		elseif action == "clear" or action == "fill" then
			-- "fill" is for the load test only: free corner pieces (two parts each), no machine checks.
			table.clear(data.plot.pieces)
			local want = if action == "fill"
				then math.clamp((...) or Build.CAP, 0, Build.CAP)
				else 0
			for i = 0, want - 1 do
				local piece = {
					id = "corner",
					x = i % 12,
					z = (i // 12) % 12,
					y = i // 144,
					r = 0,
				}
				table.insert(data.plot.pieces, Build.encode(piece))
			end
			DataService.markDirty(player)
			local folder = folderOf(player)
			if folder then
				folder:Destroy()
			end
			local t0 = os.clock()
			BuildService.sync(player)
			print("[DevBuild] pieces", #data.plot.pieces, "built in", os.clock() - t0)
		elseif action == "info" then
			local json = game:GetService("HttpService"):JSONEncode(data.plot.pieces)
			local folder = folderOf(player)
			print(
				"[DevBuild] saved",
				#data.plot.pieces,
				"bytes",
				#json,
				"shown",
				folder and #folder:GetChildren()
			)
		end
	end)
end

function BuildService.start()
	PlotService.blocksMachine = blocksMachine
	PlotService.claimed.Event:Connect(BuildService.sync)
	Remotes.get("BuildAction").OnServerEvent
		:Connect(function(player: Player, kind: unknown, ...: unknown)
			if not RateLimit.allow(player, "BuildAction") or not BuildService.active() then
				return
			end
			local ok, message
			if kind == "place" then
				local id, x, z, y, r = ...
				ok, message = BuildService.place(player, id, x, z, y, r)
			elseif kind == "remove" then
				local code = ...
				ok, message = BuildService.remove(player, code)
			else
				return
			end
			if not ok and message then
				NotifyService.send(player, message)
			end
		end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				BuildService.sync(player)
			end
			task.wait(SYNC_SECONDS)
		end
	end)
	if RunService:IsStudio() then
		devHook()
	end
end

return BuildService
