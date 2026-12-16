--!strict
-- C115: one table that says which gameplay event (as reported to JobService.note) feeds which Season 1 system.
-- JobService.note is the single event bus: each action reports once, so nothing is granted twice.
local EventBridge = {}

-- Event -> SeasonPass.XP key.
EventBridge.PASS = {
	strip = "strip",
	sell_kg = "sale",
	convoy = "convoy",
	claim = "daily_job",
	contract = "contract", -- ContractService.deliver
	full_load = "full_load_sale", -- WorldService sell-all bonus
	quest_step = "quest_step", -- QuestService, once per advanced step
	recover = "tow", -- C144: WinchService.finishJob, only after the recovery pay went through
} :: { [string]: string }

-- Event -> QuestRules step kind (target is the typeId the reporter passes; amount is the count).
EventBridge.QUEST = {
	sell_kg = "haul",
} :: { [string]: string }

function EventBridge.passEvent(event: string): string?
	return EventBridge.PASS[event]
end

function EventBridge.questKind(event: string): string?
	return EventBridge.QUEST[event]
end

return EventBridge
