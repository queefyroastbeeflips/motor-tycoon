-- C81 telemetry service: log only, flag gated, capped, never names a player.
local flagOn = true
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "telemetry" and flagOn
		end,
	},
}, {
	ReplicatedStorage = setmetatable({
		SetAttribute = function() end,
	}, {
		__index = function(_, key)
			if key == "Shared" or key == "Config" then
				return setmetatable({}, {
					__index = function(_, name)
						if name == "Config" then
							return setmetatable({}, {
								__index = function(_, n)
									return n
								end,
							})
						end
						return name
					end,
				})
			end
			return key
		end,
	}),
})
local T = load("TelemetryService")
local p: any = {}
T.joined(p, 100)
check(T.secondsIn(p, 130) == 30, "seconds since join")
check(T.report(p, "firstSale", { coins = 120, secondsIn = 30 }) == true, "a valid event is logged")
check(
	T.report(p, "firstSale", { coins = 120, secondsIn = 30 }) == false,
	"firstSale is capped at once per session"
)
check(T.report(p, "firstSale", { coins = 0 / 0, secondsIn = 3 }) == false, "NaN refused")
check(T.report(p, "nonsense", {}) == false, "unknown event refused")
check(T.report(p, "walletJump", { coins = 70000 }) == true, "walletJump is an event")
for _ = 1, 10 do
	T.report(p, "saveFailed", { attempts = 1, onRelease = true })
end
local saves = 0
for _, e in T.events do
	if e.name == "saveFailed" then
		saves += 1
	end
end
check(saves == 5, "saveFailed capped at 5")
T.safe(p, "sessionStart", { tier = "x" })
check(true, "safe never throws on bad data")
T.left(p)
check(T.report(p, "sessionStart", { tier = 1, isNew = true }) == true, "a new session counts again")
flagOn = false
check(T.report({}, "sessionStart", { tier = 1, isNew = true }) == false, "flag off logs nothing")
