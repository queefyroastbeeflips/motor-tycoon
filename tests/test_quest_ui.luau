-- C113: QuestHelper rows and HUD line from the real Story and QuestRewards config.
local load = newServer({}, nil)
local Story = load("Story")
local Rewards = load("QuestRewards")
local H = load("QuestHelper")
local first = "GusWeights"
check(Story.quests[first] ~= nil, "GusWeights exists in Story")
local rows = H.rows(Story, Rewards, first .. ":1:0")
check(#rows == 1 and rows[1].done == false, "one active quest")
check(rows[1].stepText == Story.quests[first].steps[1].text, "step text from Story")
check(rows[1].rewardText == "$1,500", rows[1].rewardText)
check(
	H.hudLine(rows) ~= ""
		and string.find(H.hudLine(rows), Story.quests[first].title, 1, true) ~= nil,
	"hud line names quest"
)
local done = H.rows(Story, Rewards, first .. ":0:0")
check(
	done[1].done and done[1].stepText == "Done" and H.hudLine(done) == "",
	"finished quest has no hud line"
)
check(
	#H.rows(Story, Rewards, nil) == 0 and #H.rows(Story, Rewards, "garbage") == 0,
	"bad log is empty"
)
check(#H.rows(Story, Rewards, "Nope:1:0") == 0, "unknown quest ignored")
local mixed = H.rows(Story, Rewards, first .. ":0:0;PeteHeatTest:1:0")
check(mixed[1].done == false and mixed[2].done == true, "active quests sort first")
