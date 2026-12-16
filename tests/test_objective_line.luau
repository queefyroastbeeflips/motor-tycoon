-- C120: finished-goal toast shows the reward and previews the next goal.
local load = newServer({}, nil)
local O = load("Objectives")
local L = load("ObjectiveLine")
check(
	L.complete({}, 25) == "Goal complete! (+$25) Next: " .. O[1].text,
	"first goal previews itself when none done"
)
check(
	L.complete({ salvage = true }, 0) == "Goal complete! Next: " .. O[2].text,
	"no reward, no amount"
)
local all = {}
for _, o in O do
	all[o.id] = true
end
check(
	string.find(L.complete(all, 50), "All starter goals done! (+$50)", 1, true) ~= nil,
	"last goal says so"
)
