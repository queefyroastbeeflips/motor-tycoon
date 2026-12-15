-- ModerationService (C57): report limits, block list cap, mutual block, auto-hide, flag off does nothing.
local flagOn = true
local handler: any = nil
local allow = true
local notes: { string } = {}
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "moderation" and flagOn
		end,
	},
	NotifyService = {
		send = function(_, m)
			table.insert(notes, m)
		end,
	},
	RateLimit = {
		allow = function()
			return allow
		end,
	},
	Remotes = {
		get = function()
			return {
				OnServerEvent = {
					Connect = function(_, fn)
						handler = fn
					end,
				},
			}
		end,
	},
	Players = {
		PlayerRemoving = { Connect = function() end },
		PlayerAdded = { Connect = function() end },
		GetPlayers = function()
			return {}
		end,
	},
}, {
	ReplicatedStorage = setmetatable({}, {
		__index = function()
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
		end,
	}),
})
local M = load("ModerationService")
local function newPlayer(id: number): any
	local attrs: { [string]: any } = {}
	return {
		UserId = id,
		GetAttribute = function(_, k)
			return attrs[k]
		end,
		SetAttribute = function(_, k, v)
			attrs[k] = v
		end,
		attrs = attrs,
	}
end

M.start()
check(handler ~= nil, "start connects ModerationAction")
local a, b, c = newPlayer(11), newPlayer(12), newPlayer(13)

check(M.report(a, 12, "scam") == true, "valid report accepted")
check(
	select(2, M.report(a, 12, "scam")) == "cooldown",
	"second report right away hits the cooldown"
)
check(select(2, M.report(a, 13, "nonsense")) == "reason", "free text reason refused")
check(select(2, M.report(a, a.UserId, "scam")) == "self", "cannot report yourself")
check(select(2, M.report(a, "x", "scam")) == "target", "junk target refused")
check(#M.recentLog() == 1, "only the accepted report is logged")

check(M.block(a, 12) == true and a.attrs.BlockedIds == "12", "block works and is published")
check(M.blocked(a, b) and M.blocked(b, a), "block is mutual")
check(not M.blocked(a, c), "others unaffected")
M.unblock(a, 12)
check(not M.blocked(a, b) and a.attrs.BlockedIds == nil, "unblock clears it")
check(M.block(a, a.UserId) == false, "cannot block yourself")
for i = 1, 50 do
	M.block(a, 1000 + i)
end
check(select(2, M.block(a, 5000)) == "full", "block list is capped at 50")

-- auto-hide at 3 distinct reporters
local r1, r2, r3 = newPlayer(21), newPlayer(22), newPlayer(23)
M.report(r1, 99, "griefing")
M.report(r1, 99, "griefing") -- same reporter again does not count twice
M.report(r2, 99, "griefing")
check(not M.hidden(99), "two reporters do not hide")
M.report(r3, 99, "griefing")
check(M.hidden(99), "three distinct reporters hide the target's offers")

-- handler: junk is ignored, flag off does nothing
handler(a, "bogus", 5)
handler(a, 42, nil)
flagOn = false
local logged = #M.recentLog()
handler(b, "report", 13, "scam")
check(#M.recentLog() == logged, "flag off: report remote does nothing")
check(not M.blocked(a, c) and not M.hidden(99), "flag off: no blocks or hides apply")
flagOn = true
allow = false
handler(b, "report", 13, "scam")
check(#M.recentLog() == logged, "rate limited call is dropped")
