-- C78 guard rules (pure) plus the log-only service. Nothing here may punish.
local flagOn = true
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "moveGuard" and flagOn
		end,
	},
}, {
	ReplicatedStorage = setmetatable({}, {
		__index = function()
			return nil
		end,
	}),
})
local G = load("MoveGuard")
local s = G.new()
check(G.sample(s, 0, 0, 1) == nil, "first sample is never judged")
check(G.sample(s, 50, 0, 2) == nil, "walking speed is fine")
check(G.sample(s, 500, 0, 3) == "teleport", "450 studs in 1 s is a teleport")
check(G.sample(s, 500, 300, 4) == nil, "a single fast sample is only a strike")
check(
	G.sample(s, 500, 600, 5) == nil and G.sample(s, 500, 900, 6) == "speed",
	"3 fast samples in a row log speed"
)
check(G.sample(s, 0 / 0, 0, 7) == "badposition", "NaN is reported")
G.grace(s, 100)
check(
	G.sample(s, 9000, 9000, 101) == nil and G.sample(s, 0, 0, 102) == nil,
	"server moves are not judged"
)
local quick = { { t = 10, amount = 40000 }, { t = 50, amount = 30000 }, { t = 100, amount = 1 } }
local over, sum = G.walletJump(quick, 55)
check(over and sum >= 70000, "70k in a minute is over the line")
over, sum = G.walletJump(quick, 100)
check(not over and sum == 30001, "old earnings fall out of the minute")
check(G.TELEPORT_JUMP > G.MAX_SPEED, "a teleport is bigger than one second of top speed")
