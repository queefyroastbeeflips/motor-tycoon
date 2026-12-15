-- C76 town reputation: favors, levels, one-time pay, caps, flag.
local flagOn = true
local datas, paid, notes = {}, {}, {}
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "townRep" and flagOn
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, _, amount)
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
local R = load("TownRep")
local S = load("TownRepService")
local attrs = {}
local p: any = {
	UserId = 1,
	SetAttribute = function(_, k, v)
		attrs[k] = v
	end,
}
datas[p] = { discoveries = {} }

check(
	R.levelFor(0) == 0 and R.levelFor(5) == 1 and R.levelFor(14) == 1 and R.levelFor(30) == 3,
	"level thresholds"
)
check(S.report(p, "Westfield", 10) == nil, "tiny sale earns nothing")
check(
	S.report(p, "Nowhere", 500) == nil and S.report(p, nil, 500) == nil,
	"unknown town earns nothing"
)
check(S.report(p, "Westfield", 0 / 0) == nil, "NaN earns nothing")
for _ = 1, 4 do
	S.report(p, "Westfield", 100)
end
check(#paid == 0 and attrs.Rep_Westfield == 0, "no level before 5 favors")
check(
	S.report(p, "Westfield", 100) == 5 and paid[1] == 100 and attrs.Rep_Westfield == 1,
	"5th favor pays level 1"
)
check(S.report(p, "Ironworks", 100) == 1, "towns count separately")
for _ = 1, 40 do
	S.report(p, "Westfield", 100)
end
check(R.favors(datas[p].discoveries, "Westfield") == 30, "favors are capped")
check(#paid == 3 and paid[3] == 1200 and attrs.Rep_Westfield == 3, "each level paid exactly once")
flagOn = false
datas[p] = { discoveries = {} }
check(S.report(p, "Westfield", 500) == nil, "flag off earns nothing")
