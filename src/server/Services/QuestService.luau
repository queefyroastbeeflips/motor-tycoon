--!strict
-- QuestService (C104, flag storyQuests): quest runner. State is stats["quest_<id>"] packed by QuestRules (no schema
-- bump). accept starts a quest from its giver; note() counts events from the other systems; finishing pays once.
-- Quests never block the main ladder. Dialogue UI, find objects and the Npcs prompt are other lanes (AI_LANES).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local Story = require(ReplicatedStorage.Shared.Config.Story)
local QuestRules = require(ReplicatedStorage.Shared.Config.QuestRules)
local QuestRewards = require(ReplicatedStorage.Shared.Config.QuestRewards)

local QuestService = {}

local function key(id: string): string
	return "quest_" .. id
end

function QuestService.state(player: Player, id: string): QuestRules.State?
	local data: any = DataService.get(player)
	return if data then QuestRules.unpack(data.stats[key(id)]) else nil
end

local function activeCount(data: any): number
	local n = 0
	for id in Story.quests do
		local s = QuestRules.unpack(data.stats[key(id)])
		if s and not s.done then
			n += 1
		end
	end
	return n
end

-- C113: QuestLog attribute for the journal ("id:step:count;..." step 0 = finished). Display only.
function QuestService.publish(player: Player)
	if not Flags.enabled("storyQuests") then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	local parts = {}
	for id in Story.quests do
		local s = QuestRules.unpack(data.stats[key(id)])
		if s then
			table.insert(parts, id .. ":" .. (if s.done then 0 else s.step) .. ":" .. s.count)
		end
	end
	table.sort(parts)
	player:SetAttribute("QuestOn", true)
	player:SetAttribute("QuestLog", table.concat(parts, ";"))
end

-- Starts a quest. Only the giver NPC may offer it (npcId must match). Idempotent for a running or finished quest.
function QuestService.accept(player: Player, id: string, npcId: string): (boolean, string)
	if not Flags.enabled("storyQuests") then
		return false, "off"
	end
	local quest = Story.quests[id]
	local data: any = DataService.get(player)
	if not quest or not data then
		return false, "bad"
	end
	if quest.giver ~= npcId then
		return false, "giver"
	end
	if data.stats[key(id)] ~= nil then
		return false, "already"
	end
	if activeCount(data) >= QuestRules.MAX_ACTIVE then
		return false, "full"
	end
	data.stats[key(id)] = QuestRules.pack(QuestRules.start())
	DataService.markDirty(player)
	NotifyService.send(player, "Quest: " .. quest.title)
	QuestService.publish(player)
	return true, "ok"
end

-- Counts one event for every active quest. Returns how many quests advanced.
function QuestService.note(player: Player, kind: string, target: string, amount: number?): number
	if not Flags.enabled("storyQuests") then
		return 0
	end
	local data: any = DataService.get(player)
	if not data then
		return 0
	end
	local advanced = 0
	for id, quest in Story.quests do
		local state = QuestRules.unpack(data.stats[key(id)])
		if state and not state.done then
			local _, moved, finished =
				QuestRules.apply(state, quest.steps, kind, target, amount or 1)
			data.stats[key(id)] = QuestRules.pack(state)
			if moved then
				advanced += 1
				DataService.markDirty(player)
				if finished then
					QuestService.finish(player, id)
				end
			end
		end
	end
	if advanced > 0 then
		pcall(
			function() -- C115: one pass XP grant per call that moved any quest (the pass caps the weekly total)
				require(script.Parent.SeasonPassService).addXp(player, "quest_step")
			end
		)
		QuestService.publish(player)
	end
	return advanced
end

-- Pays once. The packed -1 written by apply+pack is the "paid" marker, so a second call cannot pay again.
function QuestService.finish(player: Player, id: string)
	local data: any = DataService.get(player)
	local reward = QuestRewards.BY_QUEST[id]
	if not data then
		return
	end
	data.stats[key(id)] = -1
	if reward then
		if reward.coins > 0 then
			Ledger.source(player, "quest", reward.coins)
		end
		if reward.discovery then
			data.discoveries[reward.discovery] = true
		end
		if reward.ledgerPage then
			data.discoveries["ledger_page_" .. reward.ledgerPage] = true
		end
	end
	pcall(function()
		require(script.Parent.BadgeAwardService).feature(player, "quest_done")
	end)
	pcall(function() -- log-only telemetry
		require(script.Parent.TelemetryService).report(player, "questDone", { questId = id })
	end)
	NotifyService.send(player, "Quest done: " .. Story.quests[id].title)
	QuestService.publish(player)
end

-- C113: publish the journal once the profile loads.
function QuestService.start()
	game:GetService("Players").PlayerAdded:Connect(function(p: Player)
		task.spawn(function()
			while p.Parent and not DataService.get(p) do
				task.wait(1)
			end
			pcall(QuestService.publish, p)
		end)
	end)
end

return QuestService
