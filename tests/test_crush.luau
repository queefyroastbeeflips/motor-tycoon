-- The Car Crusher: cube values, and a shell becomes exactly one cube only if it is still there when the press ends.
local on, room, shell, unstripped = true, true, nil, false
local made, consumed, said = {}, 0, nil
local shellClass = nil
local timers = {}
task.delay = function(_, f)
	table.insert(timers, f)
end
local Players = {}
TweenInfo = any()
local load = newServer({
	DataService = {
		get = function()
			return {}
		end,
	},
	NotifyService = {
		send = function(_, text)
			said = text
		end,
	},
	RateLimit = {},
	PartWorldService = {
		active = function()
			return on
		end,
		hasRoom = function()
			return room
		end,
		spawnFor = function(_, rolls)
			table.insert(made, rolls[1].defId)
		end,
	},
	TowService = {
		shellOn = function()
			return shell
		end,
		unstrippedOver = function()
			return unstripped
		end,
		lock = function() end,
		consumeShell = function()
			consumed += 1
			shell = nil
		end,
	},
	WreckClassService = {
		classOf = function()
			return shellClass
		end,
	},
}, { Players = Players })
local Crush, Catalog, Routes = load("CrushService"), load("PartCatalog"), load("PartRoutes")

for class, value in
	{
		Compact = 40,
		Sedan = 60,
		SUV = 90,
		Van = 110,
		Pickup = 120,
		Bus = 260,
		Classic = 180,
		Industrial = 150,
	}
do
	local id = "cube_" .. string.lower(class)
	check(Catalog.value(id, 1, Catalog.CUBE_CONDITION) == value, id .. " value")
	local ratio = Routes.refineValue(id) / value
	check(ratio >= 1.1 and ratio <= 1.6, id .. " refine ratio " .. ratio)
	check(Routes.row(id, 1, 3).neededFor[1] == "Build ramp", id .. " is a build block")
end

local here = setmetatable({}, {
	__sub = function()
		return { Magnitude = 5 }
	end,
	__add = function(a)
		return a
	end,
})
local player = {
	UserId = 7,
	Parent = Players,
	Character = {
		FindFirstChild = function()
			return { Position = here }
		end,
	},
}
local function pad(owner)
	return setmetatable({
		Position = here,
		Parent = true,
		Size = { X = 12, Z = 12 },
		CFrame = any(),
		GetAttribute = function()
			return owner or 7
		end,
	}, nil)
end
local mine = pad()
local function press()
	return Crush.crush(player, mine)
end
local function finishAll()
	for _, f in timers do
		f()
	end
	timers = {}
end

unstripped = true
check(not press() and said == "Strip it first.", "a whole wreck is refused")
unstripped = false
check(not press() and said == "Tow a stripped shell onto the pad.", "empty pad")
shell = {}
check(not Crush.crush(player, pad(8)), "not your crusher")
on = false
check(not press(), "off does nothing")
on, room = true, false
check(not press() and consumed == 0, "no room, nothing happens")
room = true
check(press(), "starts")
check(not press(), "cannot start twice")
check(consumed == 0 and #made == 0, "nothing until the press ends")
finishAll()
check(consumed == 1 and #made == 1 and made[1] == "cube_sedan", "one shell, one sedan cube")

shell = {}
check(press(), "starts again")
shell = nil -- towed or returned during the press
finishAll()
check(consumed == 1 and #made == 1, "no cube without the shell")

shell = {}
check(press(), "starts")
player.Parent = nil
finishAll()
check(consumed == 1 and #made == 1, "no cube for someone who left")

-- V2-14: the cube matches the wreck's class.
player.Parent = Players
shell, shellClass = {}, "Bus"
check(press(), "starts on a bus")
finishAll()
check(made[#made] == "cube_bus", "a bus shell makes a bus cube")
