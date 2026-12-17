-- C74 wreck stories: pure rules plus the real service with fake save/pay/notify.
local flagOn = true
local datas, paid, notes = {}, {}, {}
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "wreckStories" and flagOn
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, kind, amount)
			table.insert(paid, amount)
			return true
		end,
	},
	NotifyService = {
		send = function(_, text)
			table.insert(notes, text)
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
local W = load("WreckStories")
local S = load("WreckStoryService")
local p: any = { UserId = 7, SetAttribute = function() end }
datas[p] = { discoveries = {} }

check(#W.LIST == 26, "twenty-six stories")
check(W.isWreck("CarWreck") and not W.isWreck("Appliance"), "only wrecks tell stories")
check(W.next({}, 7).id ~= W.next({}, 8).id, "players start at different stories")
check(S.reveal(p, "Appliance") == false and #notes == 0, "a crate reveals nothing")
check(S.reveal(p, "CarWreck") == true and #notes == 1, "a wreck reveals a story")
check(W.countFound(datas[p].discoveries) == 1, "logbook has one story")
local first = notes[1]
S.reveal(p, "CarWreck")
check(notes[2] ~= first, "the next wreck tells a different story")
for _ = 1, 3 do
	S.reveal(p, "StormWreck")
end
check(
	W.countFound(datas[p].discoveries) == 5 and paid[1] == 150,
	"5 stories pay the first milestone once"
)
for _ = 1, 30 do
	S.reveal(p, "CarWreck")
end
check(W.countFound(datas[p].discoveries) == 26, "all stories found, never more")
check(#paid == 3 and paid[3] == 1200, "each milestone paid exactly once")
check(S.reveal(p, "CarWreck") == false, "nothing left to reveal")
flagOn = false
datas[p] = { discoveries = {} }
check(
	S.reveal(p, "CarWreck") == false and W.countFound(datas[p].discoveries) == 0,
	"flag off reveals nothing"
)
