-- First-time tips: once each, priority order, quiet start, a gap between tips.
local load = newServer({}, nil)
local T = load("FirstTips")

check(T.pick({ mud = true }, {}, 30, 0, nil) == nil, "quiet at the start")
local tip = T.pick({ mud = true, night = true }, {}, 100, 0, nil)
check(tip ~= nil and tip.id == "mud", "priority order")
check(T.pick({ mud = true }, { [T.key("mud")] = true }, 100, 0, nil) == nil, "never twice")
check(T.pick({ night = true }, {}, 100, 0, 80) == nil, "gap between tips")
local later = T.pick({ night = true }, {}, 200, 0, 80)
check(later ~= nil and later.id == "night", "after the gap")
local seenIds = {}
for _, t in T.LIST do
	check(not seenIds[t.id], t.id .. " unique")
	seenIds[t.id] = true
	check(#t.text <= 100, t.id .. " short enough for a toast")
end
