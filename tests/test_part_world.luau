-- Physical parts: one part can only be held, sold or used once, caps hold, and leaving never loses one.
local V3 = {}
local function v3(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
V3.__add = function(a, b)
	return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
V3.__sub = function(a, b)
	return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
V3.__mul = function(a, n)
	return v3(a.X * n, a.Y * n, a.Z * n)
end
V3.__index = function(v, key)
	if key == "Magnitude" then
		return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z)
	end
	return nil
end
Vector3 = { new = v3, zero = v3(0, 0, 0) }
Vector2 = {
	new = function(x, y)
		return { X = x, Y = y, Magnitude = math.sqrt(x * x + y * y) }
	end,
}
local CF = {}
local function cf(position)
	return setmetatable({ Position = position }, CF)
end
CF.__mul = function(a, b)
	return cf(a.Position + b.Position)
end
CFrame = {
	new = function(a, b, c)
		return cf(if type(a) == "table" then a else v3(a or 0, b or 0, c or 0))
	end,
}

-- A made-up Instance: children are found by Name, CFrame moves Position.
local function object()
	local values, children = { Name = "", attributes = {} }, {}
	local o = {}
	function values.FindFirstChild(_, name)
		for child in children do
			if child.Name == name then
				return child
			end
		end
		return nil
	end
	function values.SetAttribute(_, key, value)
		values.attributes[key] = value
	end
	function values.GetAttribute(_, key)
		return values.attributes[key]
	end
	function values.Destroy()
		if values.Parent and values.Parent.kids then
			values.Parent.kids[o] = nil
		end
		values.Parent = nil
	end
	function values.SetNetworkOwner() end
	function values.IsDescendantOf()
		return false
	end
	function values.GetPropertyChangedSignal()
		return signal()
	end
	values.kids = children
	return setmetatable(o, {
		__index = function(_, key)
			return values[key]
		end,
		__newindex = function(_, key, value)
			if key == "CFrame" then
				values.Position = value.Position
			elseif key == "Parent" and type(value) == "table" and value.kids then
				value.kids[o] = true
			end
			values[key] = value
		end,
	})
end
Instance = {
	new = function()
		local o = object()
		o.AssemblyLinearVelocity = v3(0, 0, 0)
		o.CFrame = cf(v3(0, 0, 0))
		return o
	end,
}

local on = true
local profiles, money = {}, {}
local function newPlayer(id)
	local root = { Position = v3(0, 0, 0), CFrame = cf(v3(0, 0, 0)) }
	local humanoid = {
		Health = 100,
		WalkSpeed = 16,
		SetAttribute = function() end,
		GetAttribute = function() end,
	}
	local player = {
		UserId = id,
		CharacterAdded = signal(),
		CharacterRemoving = signal(),
		SetAttribute = function() end,
		Character = {
			FindFirstChild = function()
				return root
			end,
			FindFirstChildOfClass = function()
				return humanoid
			end,
			GetDescendants = function()
				return {}
			end,
			DescendantAdded = signal(),
		},
	}
	profiles[player] = { worldParts = {}, stash = {}, lostFound = {}, stats = { totalEarned = 0 } }
	return player, root
end
local alice, aliceRoot = newPlayer(1)
local bob, bobRoot = newPlayer(2)
local removing = signal()

local fakes = {
	Flags = {
		enabled = function()
			return on
		end,
	},
	RateLimit = { connectPrompt = function() end },
	BundleService = { carried = function() end },
	CargoService = {
		carryLimit = function()
			return 60
		end,
		refresh = function() end,
	},
	DataService = {
		get = function(player)
			return profiles[player]
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(player, _, amount)
			money[player] = (money[player] or 0) + amount
		end,
		funnel = function() end,
	},
	NotifyService = { send = function() end },
	ObjectiveService = { report = function() end },
	ProgressionService = { check = function() end },
	VehicleService = { get = function() end },
	PartRollService = {},
}
local services = {
	Players = {
		GetPlayers = function()
			return { alice, bob }
		end,
		PlayerAdded = signal(),
		PlayerRemoving = removing,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
	},
}
local load = newServer(fakes, services)
local Parts, Catalog = load("PartWorldService"), load("PartCatalog")
Parts.start()

local light
for id, def in Catalog.byId do
	if def.weight <= 10 and (not light or id < light) then
		light = id
	end
end
check(light, "the catalog has a light part")
local function rolls(n, rarity)
	local list = {}
	for i = 1, n do
		list[i] = { defId = light, rarity = rarity or 1, condition = 3 }
	end
	return list
end
local function mine(player)
	return Parts.near(player, v3(0, 0, 0), 1000, 0)
end

check(Parts.spawnFor(alice, rolls(2), v3(0, 0, 0), 1) == 2, "two parts appear")
check(#profiles[alice].worldParts == 2, "both are mirrored in the save")
local first, second = mine(alice)[1].uid, mine(alice)[2].uid

check(not Parts.pickUp(bob, first), "someone else cannot take it")
check(Parts.pickUp(alice, first), "the owner picks it up")
check(not Parts.pickUp(alice, first), "not twice")
check(not Parts.pickUp(alice, second), "hands hold one part")
check(Parts.drop(alice) and not Parts.drop(alice), "drops once")

check(not Parts.consume(bob, { first }), "someone else cannot use it up")
check(not Parts.consume(alice, { first, first }), "one part cannot count twice")
check(not Parts.consume(alice, { first, 999 }), "all or nothing")
check(#mine(alice) == 2, "a refused use takes nothing")
check(Parts.consume(alice, { first }), "used up")
check(not Parts.consume(alice, { first }), "only once")
check(#mine(alice) == 1 and #profiles[alice].worldParts == 1, "gone from world and save")

-- Sell Pad: stand on it with the part lying there.
local pad = v3(27, 0, 29)
aliceRoot.Position, aliceRoot.CFrame = pad, cf(pad)
check(Parts.pickUp(alice, second) == false, "too far to pick up from the pad")
Parts.spawnFor(alice, rolls(1, 3), pad - v3(4, 3, 0), 1)
local worth = profiles[alice].worldParts[2].v
check(Parts.sell(alice) == 0 and money[alice] == nil, "a Rare part needs a second press")
check(Parts.sell(alice) == worth and money[alice] == worth, "second press pays its value")
check(Parts.sell(alice) == 0 and money[alice] == worth, "nothing left to sell twice")
check(#profiles[alice].worldParts == 1, "sold part left the save")

-- Caps: twelve loose parts each.
check(Parts.hasRoom(bob, 12) and not Parts.hasRoom(bob, 13), "twelve is the limit")
Parts.spawnFor(bob, rolls(12), v3(0, 0, 0), 1)
check(not Parts.hasRoom(bob, 1), "full")

-- C56: strips are gated by hasRoom (spawnFor itself does not refuse); the server holds at most 150 loose parts.
do
	local id = 10
	local last
	repeat
		last = newPlayer(id)
		id += 1
		if Parts.hasRoom(last, 12) then
			Parts.spawnFor(last, rolls(12), v3(0, 0, 0), 1)
		end
	until not Parts.hasRoom(last, 12) or id > 40
	check(id <= 40, "the server cap stopped new strips")
	check(not Parts.hasRoom(last, 12), "no room for a full set once the server is near the cap")
end

-- Leaving keeps every part listed, and the next visit stores them.
removing:Fire(bob)
check(#mine(bob) == 0 and #profiles[bob].worldParts == 12, "leaving keeps the mirror")
Parts.spawnFor(bob, rolls(1), v3(0, 0, 0), 1)
check(#profiles[bob].stash == 12 and #profiles[bob].worldParts == 1, "stored on the next visit")

-- Switching the feature off removes the models but never the saved entries.
on = false
check(not Parts.active() and Parts.spawnFor(bob, rolls(1), v3(0, 0, 0), 1) == 0, "off means off")
local waits = 0
task.wait = function()
	waits += 1
	if waits > 1 then
		error("stop")
	end
end
pcall(spawned[#spawned][1])
check(#mine(bob) == 0 and #profiles[bob].worldParts == 1, "the entry is still saved")
