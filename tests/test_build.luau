-- Building pieces: packing, overlap, machines, costs, refunds, cap, flag off.
local V3 = {}
V3.__add = function(a, b)
	return setmetatable({ X = a.X + b.X, Y = a.Y + b.Y, Z = a.Z + b.Z }, V3)
end
local function v3(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
Vector3 = { new = v3 }

local flagOn, data, room, cells = true, nil, true, 12
local root = { Position = v3(20, 3, 20) }
local player = {
	Character = {
		FindFirstChild = function()
			return root
		end,
	},
	SetAttribute = function() end,
}
local plot = {
	origin = v3(0, 0, 0),
	cells = cells,
	model = {
		FindFirstChild = function()
			return nil
		end,
	},
}
local partsOn, nearby, stash = true, {}, {}
local Machines = { Press = { footprint = { X = 2, Y = 2 } } }
local load = newServer({
	Flags = {
		enabled = function()
			return flagOn
		end,
	},
	Machines = Machines,
	Materials = {
		SteelSheet = { displayName = "Steel Sheet" },
		SteelBundle = { displayName = "Bundle" },
		MixedScrap = { displayName = "Scrap" },
	},
	Yard = {
		CELL = 4,
		footprint = function(f)
			return f.X, f.Y
		end,
	},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	PlotService = {
		get = function()
			return plot
		end,
	},
	NotifyService = { send = function() end },
	PartStash = {
		add = function(_, entry)
			table.insert(stash, entry)
			return "stash"
		end,
	},
	PartWorldService = {
		active = function()
			return partsOn
		end,
		near = function()
			return table.clone(nearby)
		end,
		consume = function(_, uids)
			for i, part in nearby do
				if part.uid == uids[1] then
					table.remove(nearby, i)
					return true, { { d = part.defId, r = part.rarity } }
				end
			end
			return false
		end,
	},
	CargoService = {
		placeRewards = function(_, rewards)
			if not room then
				return false
			end
			for id, qty in rewards do
				data.inventory[id] = (data.inventory[id] or 0) + qty
			end
			return true
		end,
	},
	TruckStock = {
		count = function(_, d, id)
			return d.inventory[id] or 0
		end,
		take = function(_, d, id, qty)
			d.inventory[id] -= qty
			return true
		end,
	},
})
local Build, Service = load("Build"), load("BuildService")

-- every piece survives packing, and a full yard of the biggest numbers is under 5 KB
local biggest = 0
for _, def in Build.LIST do
	for _, x in { 0, 7, 15 } do
		for y = 0, Build.MAX_LEVEL do
			for r = 0, 3 do
				local n = Build.encode({ id = def.id, x = x, z = 15 - x, y = y, r = r })
				biggest = math.max(biggest, n)
				local p = Build.decode(n)
				check(
					p and p.id == def.id and p.x == x and p.z == 15 - x and p.y == y and p.r == r,
					"round trip " .. def.id
				)
			end
		end
	end
end
check(Build.CAP * (#tostring(biggest) + 1) < 5000, "400 pieces under 5 KB")
check(Build.decode(3) == nil and Build.decode("x") == nil and Build.decode(1.5) == nil, "junk")

local function fresh()
	data = {
		inventory = { SteelSheet = 20, SteelBundle = 2, MixedScrap = 8 },
		plot = { placed = {}, pieces = {}, pieceParts = {} },
	}
	flagOn, room = true, true
	root.Position = v3(20, 3, 20)
end

fresh()
check(Service.place(player, "wall", 1, 1, 0, 1), "wall")
check(data.inventory.SteelSheet == 18 and #data.plot.pieces == 1, "paid once")
check(not Service.place(player, "wall", 1, 1, 0, 1), "same spot")
check(not Service.place(player, "wall", 2, 1, 0, 3), "the neighbour cell shares that edge")
check(not Service.place(player, "corner", 1, 1, 0, 0), "corner over a wall")
check(data.inventory.SteelSheet == 18, "refusals are free")
check(Service.place(player, "wall", 1, 1, 1, 1), "upstairs")
check(Service.place(player, "floor", 1, 1, 1, 0), "upper floor")
check(not Service.place(player, "roof", 1, 1, 0, 0), "roof of level 0 is floor of level 1")
for _, bad in
	{
		{ "wall", 12, 0, 0, 0 },
		{ "wall", -1, 0, 0, 0 },
		{ "wall", 0.5, 0, 0, 0 },
		{ "wall", 0, 0, 3, 0 },
		{ "wall", 0, 0, 0, 4 },
		{ "wall", 0 / 0, 0, 0, 0 },
		{ "lamp", 0, 0, 0, 0 },
		{ 7, 0, 0, 0, 0 },
	}
do
	check(not Service.place(player, table.unpack(bad)), "bad arguments")
end

-- machines: a 2x2 press at (4, 4)
fresh()
data.plot.placed = { { machineId = "Press", cx = 4, cz = 4, rot = 0 } }
check(not Service.place(player, "floor", 4, 4, 0, 0), "floor under a machine")
check(not Service.place(player, "wall", 4, 4, 0, 1), "wall through a machine")
check(Service.place(player, "wall", 4, 4, 0, 0), "wall along its side")
check(Service.place(player, "floor", 5, 5, 1, 0), "floor above it")

-- materials, distance, cap
fresh()
data.inventory.SteelSheet = 1
check(not Service.place(player, "wall", 0, 0, 0, 0) and data.inventory.SteelSheet == 1, "short")
data.inventory.SteelSheet = 2
root.Position = v3(200, 3, 20)
check(not Service.place(player, "wall", 0, 0, 0, 0), "too far from the yard")
root.Position = v3(20, 3, 20)
for i = 1, Build.CAP do
	data.plot.pieces[i] = 0
end
check(not Service.place(player, "wall", 0, 0, 0, 0), "cap")

-- remove gives everything back, or keeps the piece
fresh()
Service.place(player, "roof", 2, 2, 0, 0)
local code = data.plot.pieces[1]
room = false
check(not Service.remove(player, code) and #data.plot.pieces == 1, "no room keeps it")
room = true
check(Service.remove(player, code), "removed")
check(#data.plot.pieces == 0 and data.inventory.SteelBundle == 2, "refunded")
check(not Service.remove(player, code) and data.inventory.SteelBundle == 2, "never twice")

-- off means off
fresh()
Service.place(player, "wall", 0, 0, 0, 0)
flagOn = false
check(not Service.place(player, "wall", 3, 3, 0, 0), "off: no placing")
check(not Service.remove(player, data.plot.pieces[1]), "off: no removing")
check(#data.plot.pieces == 1, "off: the save is left alone")

-- car part pieces: need the part, use the plainest one, give it back to the stash
fresh()
nearby, stash = { { uid = 1, defId = "sedan_hood", rarity = 1 } }, {}
check(not Service.place(player, "door", 0, 0, 0, 0), "a hood is not a door")
check(data.inventory.SteelSheet == 20 and #nearby == 1, "nothing taken")
nearby = {
	{ uid = 2, defId = "suv_door", rarity = 4 },
	{ uid = 3, defId = "sedan_door", rarity = 1 },
}
partsOn = false
check(not Service.place(player, "door", 0, 0, 0, 0) and #nearby == 2, "car parts off")
partsOn = true
check(Service.place(player, "door", 0, 0, 0, 0), "door")
check(#nearby == 1 and nearby[1].uid == 2 and data.inventory.SteelSheet == 18, "plain door used")
local doorCode = data.plot.pieces[1]
check(data.plot.pieceParts[tostring(doorCode)].d == "sedan_door", "part saved with the piece")
check(Service.remove(player, doorCode), "take it down")
check(#stash == 1 and stash[1].d == "sedan_door", "part back in the stash")
check(next(data.plot.pieceParts) == nil and data.inventory.SteelSheet == 20, "sheets back")
check(not Service.remove(player, doorCode) and #stash == 1, "never twice")
nearby = { { uid = 4, defId = "sedan_glass", rarity = 1 } }
check(Service.place(player, "window", 3, 3, 0, 0), "window costs only glass")
room = false
check(Service.remove(player, data.plot.pieces[1]) and #stash == 2, "no materials, no room needed")

-- garage door takes two edges and must stay inside
fresh()
nearby = {
	{ uid = 5, defId = "sedan_hood", rarity = 1 },
	{ uid = 6, defId = "sedan_hood", rarity = 1 },
}
check(not Service.place(player, "garage", 11, 0, 0, 0), "second half outside")
check(not Service.place(player, "garage", 0, 11, 0, 1), "second half outside, sideways")
check(Service.place(player, "garage", 2, 2, 0, 0), "garage")
check(not Service.place(player, "wall", 3, 2, 0, 0), "its second cell is taken")
data.plot.placed = { { machineId = "Press", cx = 4, cz = 4, rot = 0 } }
check(
	Build.hitsMachine(
		{ id = "garage", x = 4, z = 5, y = 0, r = 0 },
		{ cx = 4, cz = 4, w = 2, d = 2 }
	),
	"through a machine"
)

-- ramps take the floor's place
fresh()
data.inventory.SteelBundle = 4
check(Service.place(player, "ramp", 1, 1, 0, 1), "ramp")
check(not Service.place(player, "floor", 1, 1, 0, 0) and data.inventory.SteelBundle == 2, "shared")

-- door shapes: shut is in the wall line, open is out of it
for r = 0, 3 do
	local boxes = Build.boxes({ id = "door", x = 2, z = 2, y = 0, r = r })
	local panel = boxes[#boxes]
	check(panel.role == "panel" and panel.open ~= nil, "panel")
	check(panel.size[2] == panel.open.size[2], "same height open")
	check(
		panel.size[1] == panel.open.size[3] and panel.size[3] == panel.open.size[1],
		"quarter turn"
	)
end

-- G226: BuildUi ghost colors migrate to live colorblind-safe tokens and 1.4x bar/hint wrap headroom
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local buildSrc = CLIENT_SOURCES["BuildUi.client.luau"] or ""
	check(
		#buildSrc > 0
			and string.find(buildSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(buildSrc, "pal.SUCCESS_TEXT else pal.ERROR", 1, true) ~= nil
			and string.find(buildSrc, "made.TextWrapped = true", 1, true) ~= nil
			and string.find(buildSrc, "hint.TextWrapped = true", 1, true) ~= nil,
		"G226: BuildUi eliminates raw Color3.fromRGB ghost colors and enables 1.4x wrapping on bar buttons & hint"
	)
end
