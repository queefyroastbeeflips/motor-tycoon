-- A Rare part is never shredded on the first press, and the Shredder does nothing while parts are off.
local on, found, consumed = true, {}, 0
local data = {
	inventory = {},
	pendingJobs = {},
	plot = { placed = { { machineId = "Shredder", uid = 1 } } },
}
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	ObjectiveService = { report = function() end },
	NotifyService = { send = function() end },
	EconomyService = {},
	CodexService = {},
	BundleService = {},
	RateLimit = {},
	PartWorldService = {
		active = function()
			return on
		end,
		near = function()
			return found
		end,
		consume = function(_, uids)
			consumed += #uids
			return true
		end,
	},
}, nil)
local Shred = load("ShredService")

local here = setmetatable({}, {
	__sub = function()
		return { Magnitude = 5 }
	end,
})
local player = {
	UserId = 7,
	Character = {
		FindFirstChild = function()
			return { Position = here }
		end,
	},
}
local function machine(owner)
	return {
		Position = here,
		GetAttribute = function(_, name)
			return if name == "MachineUid" then 1 else owner
		end,
	}
end
local common = { uid = 1, defId = "compact_door", rarity = 1 }
local rare = { uid = 2, defId = "compact_engine", rarity = 3 }
local unknown = { uid = 3, defId = "gone_part", rarity = 1 }

found = { common, rare }
check(Shred.shred(player, machine(8)) == 0 and consumed == 0, "not your machine")
on = false
check(Shred.shred(player, machine(7)) == 0 and consumed == 0, "off does nothing")
on = true
check(Shred.shred(player, machine(7)) == 0 and consumed == 0, "rare: first press only warns")
check(#data.pendingJobs == 0, "no job after a warning")
found = { common, rare, { uid = 4, defId = "compact_door", rarity = 1 } }
check(Shred.shred(player, machine(7)) == 0 and consumed == 0, "a changed pile asks again")
check(Shred.shred(player, machine(7)) == 3 and consumed == 3, "second press shreds")

data.pendingJobs, consumed = {}, 0
found = { unknown }
check(
	Shred.shred(player, machine(7)) == 0 and consumed == 0,
	"a part with no yield is never destroyed"
)
found = { common, unknown }
check(Shred.shred(player, machine(7)) == 1 and consumed == 1, "commons need one press")
