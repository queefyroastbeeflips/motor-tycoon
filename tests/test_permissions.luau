-- Plot permissions: the two lists never overlap, stay small, and blocked players are moved out.
local profiles, moved, driven = {}, {}, nil
local function newPlayer(id)
	local player = { UserId = id, DisplayName = "p" .. id, Parent = true }
	profiles[player] = { permissions = { allow = {}, deny = {} } }
	return player
end
local owner, guest, other = newPlayer(1), newPlayer(2), newPlayer(3)
local here = { owner, guest, other }
local flag = true
Vector3 = {
	new = function(x, y, z)
		return setmetatable({ X = x, Y = y, Z = z }, {
			__sub = function(a, b)
				return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
			end,
		})
	end,
}
CFrame = {
	new = function(p)
		return p
	end,
}
local seat = {}
local load = newServer({
	Flags = {
		enabled = function()
			return flag
		end,
	},
	DataService = {
		get = function(p)
			return profiles[p]
		end,
		markDirty = function() end,
	},
	NotifyService = { send = function() end },
	RateLimit = {},
	Remotes = {},
	PlotService = {
		get = function(p)
			if p == owner then
				return { origin = Vector3.new(0, 0, 0), cells = 12 }
			end
			return nil
		end,
	},
	VehicleService = {
		get = function(p)
			if p == owner then
				return { seat = seat }
			end
			return nil
		end,
	},
}, {
	Players = {
		GetPlayers = function()
			return here
		end,
		GetPlayerFromCharacter = function(_, character)
			return character.player
		end,
		GetNameFromUserIdAsync = function(_, id)
			return "gone" .. id
		end,
	},
})
local P, Service = load("Permissions"), load("PermissionService")
local data = profiles[owner]
local lists = data.permissions

check(P.role(lists, 1, 1) == "owner" and P.role(lists, 1, 2) == "visitor", "defaults")
check(not P.set(lists, 1, 1, "blocked"), "cannot list yourself")
check(not P.set(lists, 1, 1.5, "trusted") and not P.set(lists, 1, 2, "admin"), "bad input")
check(P.set(lists, 1, 2, "trusted") and P.set(lists, 1, 2, "trusted"), "trust")
check(#lists.allow == 1 and P.canUse(lists, 1, 2), "listed once")
check(P.set(lists, 1, 2, "blocked") and #lists.allow == 0 and #lists.deny == 1, "never both")
check(not P.canUse(lists, 1, 2), "blocked cannot use")
check(P.set(lists, 1, 2, "visitor") and #lists.deny == 0, "removed")
for i = 1, P.MAX do
	P.set(lists, 1, 100 + i, "trusted")
end
P.set(lists, 1, 2, "blocked")
local ok, reason = P.set(lists, 1, 2, "trusted")
check(not ok and reason == "full" and P.role(lists, 1, 2) == "blocked", "full list changes nothing")

local x, z = P.pushOut(1, 20, 0, 0, 48, 3)
check(x == -3 and z == 20, "out by the nearest side")
x, z = P.pushOut(20, 47, 0, 0, 48, 3)
check(x == 20 and z == 51, "out by the far side")
check(P.pushOut(60, 20, 0, 0, 48, 3) == nil, "already outside")

check(Service.clear(owner) and #lists.allow == 0 and #lists.deny == 0, "clear")
check(not Service.set(owner, 999, "blocked"), "cannot add someone who is not here")
check(not Service.set(owner, "2", "blocked") and not Service.set(owner, 2, {}), "bad types")
-- C136: junk ids and roles never error and never change the lists.
do
	local junkIds: { any } = {
		0 / 0,
		math.huge,
		-math.huge,
		1e300,
		-5,
		2.5,
		"2",
		true,
		{},
		buffer.create(1),
		function() end,
	}
	local junkRoles: { any } = { 0 / 0, 1, true, {}, "", string.rep("x", 5000), "ADMIN", "owner" }
	local before = #lists.allow + #lists.deny
	local clean = true
	for _, id in junkIds do
		for _, r in junkRoles do
			local ok, res = pcall(Service.set, owner, id, r)
			if not ok or res ~= false then
				clean = false
			end
		end
		local ok, res = pcall(Service.set, owner, id, "blocked")
		if not ok or res ~= false then
			clean = false
		end
	end
	check(clean, "junk ids and roles are refused without error")
	check(#lists.allow + #lists.deny == before, "junk ids and roles change no list")
end
check(Service.set(owner, 2, "blocked"), "block someone here")
here = { owner }
check(Service.set(owner, 2, "visitor"), "an absent listed player can still be removed")
here = { owner, guest, other }
lists.deny = { 2, 77 }
local rows = Service.state(owner)
check(#rows == 3, "everyone here plus the absent one, never yourself")

local function character(player, x_, z_)
	local root = { Position = Vector3.new(x_, 3, z_) }
	local humanoid = { SeatPart = nil }
	player.Character = {
		FindFirstChild = function()
			return root
		end,
		FindFirstChildOfClass = function()
			return humanoid
		end,
		PivotTo = function(_, to)
			moved[player] = to
		end,
	}
end
character(owner, 20, 20)
character(guest, 2, 20)
character(other, 20, 20)
Service.step()
check(moved[guest] and moved[guest].X == -3, "blocked guest is put out")
check(not moved[other] and not moved[owner], "visitors and the owner stay")

-- Only someone still trusted may stay in the driver's seat.
local sitter = { Sit = true, Parent = { player = other } }
seat.Occupant = sitter
Service.set(owner, 3, "trusted")
Service.step()
check(sitter.Sit == true, "trusted driver stays")
Service.set(owner, 3, "visitor")
Service.step()
check(sitter.Sit == false, "trust removed: out of the seat")

-- A blocked driver leaves with the truck, out the front.
local welded = true
local ownSeat = {
	FindFirstChild = function(_, name)
		return if welded and name == "SeatWeld" then { Destroy = function() end } else nil
	end,
}
local drivenTo
local truck = {
	seat = ownSeat,
	model = {
		GetPivot = function()
			return setmetatable({}, {
				__add = function(_, offset)
					return offset
				end,
			})
		end,
	},
}
local vehicles = load("VehicleService")
local plainGet = vehicles.get
vehicles.get = function(p)
	if p == guest then
		return truck
	end
	return plainGet(p)
end
vehicles.teleport = function(_, to)
	drivenTo = to
end
character(guest, 2, 20)
guest.Character.FindFirstChildOfClass = function()
	return { SeatPart = ownSeat }
end
moved = {}
Service.step()
check(drivenTo and not moved[guest], "the truck is moved, not just the driver")
check(drivenTo.X == 0 and drivenTo.Z == 48 + 8 - 20, "straight out the front")
-- A SeatPart left behind after a forced unseat (no weld): move the person, not the truck.
drivenTo, moved, welded = nil, {}, false
Service.step()
check(not drivenTo and moved[guest], "no weld means not driving")
welded = true
vehicles.get = plainGet
character(guest, 2, 20)

moved, flag = {}, false
Service.step()
check(not moved[guest] and not Service.set(owner, 3, "blocked"), "flag off does nothing")

-- An old save gets empty lists.
local DS = newServer({}, nil)
local migrated = DS("DataService").migrate({
	schemaVersion = 5,
	money = 5,
	plot = { placed = {} },
})
check(#migrated.permissions.allow == 0 and #migrated.permissions.deny == 0, "old save migrates")
check(migrated.money == 5 and migrated.schemaVersion == 17, "nothing else lost")
