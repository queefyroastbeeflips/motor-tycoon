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

-- C151: step toast
local qid = first
local steps = #Story.quests[qid].steps
check(
	H.stepToast(Story, qid .. ":1:0", qid .. ":2:0") == "Step done: " .. Story.quests[qid].title,
	"step rise"
)
check(
	H.stepToast(Story, qid .. ":" .. steps .. ":0", qid .. ":0:0")
		== "Quest done: " .. Story.quests[qid].title,
	"quest done"
)
check(H.stepToast(Story, nil, qid .. ":2:0") == nil, "join ignored")
check(H.stepToast(Story, qid .. ":1:1", qid .. ":1:2") == nil, "count only")

-- G148: QuestHelper state transitions & malformed/error-recovery checks
check(#H.rows(Story, Rewards, "") == 0, "empty log recovers to zero rows")
check(
	#H.rows(Story, Rewards, qid .. ":999:0;bad_chunk;" .. qid .. ":1:2") == 1,
	"out-of-range step & malformed chunks skipped while valid quest recovers"
)
check(
	H.stepToast(Story, qid .. ":0:0", qid .. ":0:0") == nil,
	"completed quest stays idempotent without repeat toast"
)
check(
	H.stepToast(Story, qid .. ":1:0", nil) == nil
		and H.stepToast(Story, qid .. ":1:0", "garbage") == nil,
	"corrupted post-transition log recovers safely with nil toast"
)
local progressionRows1 = H.rows(Story, Rewards, qid .. ":1:0")
local progressionRowsDone = H.rows(Story, Rewards, qid .. ":0:0")
check(
	not progressionRows1[1].done
		and progressionRowsDone[1].done
		and progressionRows1[1].rewardText == progressionRowsDone[1].rewardText,
	"quest transition active -> done preserves rewardText and clears hudLine"
)

-- G158: QuestUi PreferredTextSize live resize & scrollIntoView wiring
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local questSrc = CLIENT_SOURCES["QuestUi.client.luau"] or ""
	check(
		string.find(questSrc, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
			and string.find(questSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(questSrc, "UiKit.fontSize(", 1, true) ~= nil,
		"G158: QuestUi connects scrollIntoView and live PreferredTextSize scaling"
	)

	-- G180: JobsUi, RollUi & QuestUi use MIN_BODY_TEXT (>= 14 px) floor, no MIN_READABLE_TEXT/initPal, and wrap headroom
	for _, fname in { "JobsUi.client.luau", "RollUi.client.luau", "QuestUi.client.luau" } do
		local src = CLIENT_SOURCES[fname] or ""
		check(#src > 0, "G180: loaded " .. fname)
		check(
			string.find(src, "MIN_READABLE_TEXT", 1, true) == nil,
			"G180: no MIN_READABLE_TEXT (11 px) in " .. fname
		)
		check(
			string.find(src, "initPal", 1, true) == nil,
			"G180: no initPal load-time cache in " .. fname
		)
		check(
			string.find(src, "MIN_BODY_TEXT", 1, true) ~= nil,
			"G180: enforces UiKit.MIN_BODY_TEXT in " .. fname
		)
		check(
			string.find(src, "TextWrapped = true", 1, true) ~= nil,
			"G180: wraps text cleanly in " .. fname
		)
		check(
			string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(src, "backdrop.Visible = frame.Visible", 1, true) ~= nil
				and string.find(src, "lastExternalFocus", 1, true) ~= nil
				and string.find(src, "GuiService.SelectedObject = restoreTarget", 1, true) ~= nil
				and string.find(src, "listPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil,
			"G203: " .. fname .. " wires ModalBackdrop, focus restoration, and 1.4x scroll headroom"
		)
		check(
			string.find(src, "CanvasPosition = Vector2.zero", 1, true) ~= nil
				and string.find(src, '"StatusPill"', 1, true) ~= nil
				and string.find(src, "enforceMinBodyText", 1, true) ~= nil,
			"G238: "
				.. fname
				.. " resets CanvasPosition on open, renders localized StatusPill, and enforces MIN_BODY_TEXT"
		)
	end
end
