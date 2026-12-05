--!strict
-- BuildService (BUILD_QUEUE_V2 V2-9, first slice): the owner places and removes building pieces on their own yard.
-- Pieces cost materials from hands and the nearby truck, and removing one gives all of them back. Each piece is one
-- number in data.plot.pieces (Config/Build). Window, door and garage door also take one car part (flag physicalParts),
-- kept in data.plot.pieceParts and put in the Parts Stash when the piece comes down. Owner only (Q41). Off unless
-- Flags.building: nothing is built and no request is accepted, and saved pieces are left alone.
-- NOT built yet: the Workshop station, lamp, sign, display shelf, paint, rust tint.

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
local PartStash = require(script.Parent.PartStash)
local PartWorldService = require(script.Parent.PartWorldService)
local PlotService = require(script.Parent.PlotService)
local TruckStock = require(script.Parent.TruckStock)

local BuildService = {}

local FOLDER = "Pieces"
local REACH = 24 -- studs outside the yard from which its owner may still build
local SYNC_SECONDS = 1
local PART_REACH = 24 -- a part this close to the builder (in hand or lying there) can be used
local TRUCK_REACH = 30

local LOOK: { [string]: { color: { number }, material: string } } = {
	wall = { color = { 130, 136, 145 }, material = "Metal" },
	corner = { color = { 130, 136, 145 }, material = "Metal" },
	floor = { color = { 105, 108, 114 }, material = "DiamondPlate" },
	roof = { color = { 120, 80, 62 }, material = "CorrodedMetal" },
	fence = { color = { 150, 110, 80 }, material = "CorrodedMetal" },
	ramp = { color = { 105, 108, 114 }, material = "DiamondPlate" },
	window = { color = { 130, 136, 145 }, material = "Metal" },
	door = { color = { 130, 136, 145 }, material = "Metal" },
	garage = { color = { 130, 136, 145 }, material = "Metal" },
}
local PANEL_COLOR = { 150, 60, 45 }
local GLASS_COLOR = { 170, 215, 235 }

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

local function needText(def: Build.Def): string
	local text = costText(def.cost)
	if def.part then
		text = if text == "" then def.part.text else text .. " + " .. def.part.text
	end
	return text
end

local function folderOf(player: Player): Instance?
	local plot = PlotService.get(player)
	return plot and plot.model:FindFirstChild(FOLDER)
end

local function vector(v: { number }): Vector3
	return Vector3.new(v[1], v[2], v[3])
end

local function color(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Only the owner works a door (Q41: trusted players keep to the truck).
local function addDoorPrompt(owner: Player, part: BasePart, origin: Vector3, box: Build.Box)
	local open = box.open
	if not open then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "DoorPrompt"
	prompt.ActionText = "Open"
	prompt.ObjectText = "Door"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	local isOpen = false
	RateLimit.connectPrompt(prompt, "BuildService.door", function(who: Player)
		if who ~= owner then
			NotifyService.send(who, "That's not your door.")
			return
		end
		isOpen = not isOpen
		part.Size = vector(if isOpen then open.size else box.size)
		part.Position = origin + vector(if isOpen then open.at else box.at)
		part.CanCollide = not isOpen
		prompt.ActionText = if isOpen then "Close" else "Open"
	end)
end

local function addModel(
	owner: Player,
	folder: Instance,
	origin: Vector3,
	n: number,
	piece: Build.Piece
)
	local look = LOOK[piece.id]
	local model = Instance.new("Model")
	model.Name = tostring(n)
	model:SetAttribute("Code", n)
	for _, box in Build.boxes(piece) do
		local part: BasePart = if box.role == "wedge"
			then Instance.new("WedgePart")
			else Instance.new("Part")
		part.Name = "Piece"
		part.Anchored = true
		part.Size = vector(box.size)
		part.Position = origin + vector(box.at)
		part.Color = color(look.color)
		part.Material = (Enum.Material :: any)[look.material]
		if box.role == "wedge" then
			-- a WedgePart rises toward +Z; turn it to rise toward the chosen side (0 north, 1 east, ...)
			part.CFrame = CFrame.new(origin + vector(box.at))
				* CFrame.Angles(0, math.rad(180 - 90 * (box.turn or 0)), 0)
		elseif box.role == "glass" then
			part.Color = color(GLASS_COLOR)
			part.Material = Enum.Material.Glass
			part.Transparency = 0.5
		elseif box.role == "panel" then
			part.Color = color(PANEL_COLOR)
		end
		part.Parent = model
		if box.role == "panel" then
			addDoorPrompt(owner, part, origin, box)
		end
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
	player:SetAttribute("BuildParts", on and PartWorldService.active())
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
			addModel(player, made, plot.origin, n, piece)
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
			return false, "You need " .. needText(def) .. " with you."
		end
	end
	local partUid: number? = nil
	if def.part then
		if not PartWorldService.active() then
			return false, "That needs car parts, which are not available yet."
		end
		local root = (player.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
		local best: number? = nil
		for _, found in PartWorldService.near(player, root.Position, PART_REACH, TRUCK_REACH) do
			-- the plainest matching part, so a rare one is not walled in by accident
			if string.sub(found.defId, -#def.part.match) == def.part.match then
				if not best or found.rarity < best then
					best, partUid = found.rarity, found.uid
				end
			end
		end
		if not partUid then
			return false, "Bring " .. def.part.text .. " (by hand or in your truck)."
		end
	end

	-- Everything was checked above and nothing below yields.
	local entry = nil
	if partUid then
		local used, entries = PartWorldService.consume(player, { partUid })
		if not used or not entries then
			return false, "That part moved. Try again."
		end
		entry = entries[1]
	end
	for materialId, qty in def.cost do
		TruckStock.take(player, data, materialId, qty)
	end
	local n = Build.encode(piece)
	table.insert(data.plot.pieces, n)
	if entry then
		data.plot.pieceParts[tostring(n)] = entry
	end
	DataService.markDirty(player)
	local folder = folderOf(player)
	if folder then
		addModel(player, folder, plot.origin, n, piece)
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
	local cost = Build.byId[piece.id].cost
	if next(cost) and not CargoService.placeRewards(player, table.clone(cost)) then
		return false, nil
	end
	local index = table.find(data.plot.pieces, code)
	if index then
		table.remove(data.plot.pieces, index)
	end
	local entry = data.plot.pieceParts[tostring(code)]
	if entry then
		data.plot.pieceParts[tostring(code)] = nil
		local where = PartStash.add(data, entry, os.time())
		local place = if where == "stash" then "Parts Stash" else "lost and found"
		NotifyService.send(player, "The car part went to your " .. place .. ".")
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
			-- Parts inside pieces are put away first so the test never deletes one.
			for key, entry in data.plot.pieceParts do
				PartStash.add(data, entry, os.time())
				data.plot.pieceParts[key] = nil
			end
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
