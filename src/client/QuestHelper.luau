--!strict
-- C113: pure rows for the quest journal and the HUD line. Input is the Story config, QuestRewards and the QuestLog
-- player attribute the server publishes ("id:step:count;id2:step:count", step 0 = finished).
local Strings = require(script.Parent:WaitForChild("Strings"))
local QuestHelper = {}

export type Row = {
	id: string,
	title: string,
	stepText: string,
	progress: string,
	done: boolean,
	rewardText: string,
}

local function comma(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

function QuestHelper.parse(log: unknown): { { id: string, step: number, count: number } }
	local out = {}
	if type(log) ~= "string" then
		return out
	end
	for id, step, count in string.gmatch(log, "([%w_]+):(%d+):(%d+)") do
		table.insert(
			out,
			{ id = id, step = tonumber(step) :: number, count = tonumber(count) :: number }
		)
	end
	return out
end

function QuestHelper.rows(Story: any, Rewards: any, log: unknown): { Row }
	local out: { Row } = {}
	for _, e in QuestHelper.parse(log) do
		local quest = Story.quests[e.id]
		if quest then
			local reward = Rewards.BY_QUEST[e.id]
			local rewardText = if reward and reward.coins > 0
				then "$" .. comma(reward.coins)
				else ""
			if e.step == 0 then
				table.insert(out, {
					id = e.id,
					title = quest.title,
					stepText = Strings.t("QUEST_STEP_DONE_LABEL"),
					progress = "",
					done = true,
					rewardText = rewardText,
				})
			else
				local step = quest.steps[e.step]
				if step then
					table.insert(out, {
						id = e.id,
						title = quest.title,
						stepText = step.text,
						progress = if step.count > 1 then e.count .. " / " .. step.count else "",
						done = false,
						rewardText = rewardText,
					})
				end
			end
		end
	end
	table.sort(out, function(a, b)
		if a.done ~= b.done then
			return not a.done
		end
		return a.title < b.title
	end)
	return out
end

-- One short HUD line for the first unfinished quest, or "" when there is none.
function QuestHelper.hudLine(rows: { Row }): string
	for _, row in rows do
		if not row.done then
			return row.title
				.. ": "
				.. row.stepText
				.. (if row.progress ~= "" then " (" .. row.progress .. ")" else "")
		end
	end
	return ""
end

-- C151: toast text when a quest moves on. Compares the log at join/last change with the new one.
-- A step counts as finished when the step number rises or the quest reaches 0 (done). nil if nothing finished.
function QuestHelper.stepToast(Story: any, before: unknown, after: unknown): string?
	if type(before) ~= "string" then
		return nil
	end
	local old = {}
	for _, e in QuestHelper.parse(before) do
		old[e.id] = e
	end
	for _, e in QuestHelper.parse(after) do
		local prev = old[e.id]
		local quest = Story.quests[e.id]
		if prev and quest and prev.step ~= 0 then
			if e.step == 0 then
				return Strings.fmt("QUEST_TOAST_DONE_FMT", quest.title)
			elseif e.step > prev.step then
				return Strings.fmt("QUEST_TOAST_STEP_FMT", quest.title)
			end
		end
	end
	return nil
end

return QuestHelper
