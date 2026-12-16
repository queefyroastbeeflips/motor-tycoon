--!strict
-- JobService (UPDATE1_SPECS U5): Mayor Cho's daily jobs. Three a day per player, counted on the server from events
-- other services report with JobService.note. The client only asks to claim or reroll (remote JobAction) and shows the
-- JobState it is sent. Pay is Ledger kind "daily" times the tier scale. Saved in data.jobs (schema v16).
-- A new UTC day replaces unfinished jobs; a finished but unclaimed job is paid at the day change (never lose a reward).
-- Flag dailyJobs ships OFF: with it off nothing is counted, offered or paid, and start() connects nothing.
-- NOT built here: the board and Jobs tab (client), and the events listed as unwired in Config/Jobs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Jobs = require(ReplicatedStorage.Shared.Config.Jobs)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local WeatherService = require(script.Parent.WeatherService)

local JobService = {}

local function now(): number
	return os.time()
end

local function syncFlags()
	Jobs.FLAGS_ON.winch = Flags.enabled("winch")
end

local function stormy(): boolean
	return WeatherService.get() == "Storm"
end

local function tierOf(data: any): number
	return Tiers.of(data.unlocks)
end

local function stateOf(data: any): Jobs.State
	if typeof(data.jobs) ~= "table" then
		data.jobs = Jobs.empty()
	end
	return data.jobs
end

local function send(player: Player, data: any)
	local state = stateOf(data)
	local rows = {}
	for index, entry in state.list do
		local job = Jobs.get(entry.id)
		if job then
			table.insert(rows, {
				index = index,
				label = job.label,
				target = entry.target,
				progress = entry.progress,
				claimed = entry.claimed,
				reward = Jobs.reward(job, tierOf(data)),
			})
		end
	end
	Remotes.get("JobState"):FireClient(player, { rows = rows, canReroll = not state.rerolled })
end

local function pay(player: Player, data: any, coins: number)
	Ledger.source(player, "daily", coins)
	data.stats.totalEarned += coins
	DataService.markDirty(player)
end

-- Brings the player's jobs to today and pays any finished job left unclaimed from an earlier day.
function JobService.refresh(player: Player)
	if not Flags.enabled("dailyJobs") then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	local state = stateOf(data)
	local tier = tierOf(data)
	syncFlags()
	local owed = Jobs.rollover(state, Jobs.dayOf(now()), player.UserId, tier, stormy())
	if owed > 0 then
		pay(player, data, owed)
		NotifyService.send(player, "Yesterday's finished jobs paid out: " .. owed .. " coins.")
	end
	DataService.markDirty(player)
	send(player, data)
end

-- Other services call this when something a job counts happens. Cheap when the flag is off.
function JobService.note(player: Player, event: string, typeId: string?, amount: number?)
	pcall(function() -- C115: one bridge decides what each event feeds (pass XP, quest steps)
		local Bridge = require(ReplicatedStorage.Shared.Config.EventBridge)
		local passKey = Bridge.passEvent(event)
		if passKey then
			require(script.Parent.SeasonPassService).addXp(player, passKey)
		end
		local kind = Bridge.questKind(event)
		if kind and typeId then
			require(script.Parent.QuestService).note(player, kind, typeId, amount)
		end
	end)
	pcall(function() -- C98: skill counts ride on the same events
		require(script.Parent.SkillService).note(
			player,
			if event == "strip" then "strip" else event,
			amount
		)
	end)
	if not Flags.enabled("dailyJobs") then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	local state = stateOf(data)
	if state.day ~= Jobs.dayOf(now()) then
		JobService.refresh(player)
	end
	if Jobs.note(state, event, typeId, amount or 1) then
		DataService.markDirty(player)
		send(player, data)
	end
end

function JobService.claim(player: Player, index: unknown)
	if
		not Flags.enabled("dailyJobs")
		or typeof(index) ~= "number"
		or index ~= math.floor(index)
	then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	local coins = Jobs.claim(stateOf(data), index, tierOf(data))
	if coins then
		pay(player, data, coins)
		JobService.note(player, "claim", nil, 1)
		NotifyService.send(player, "Job done: +" .. coins .. " coins.")
		send(player, data)
	end
end

function JobService.reroll(player: Player, index: unknown)
	if
		not Flags.enabled("dailyJobs")
		or typeof(index) ~= "number"
		or index ~= math.floor(index)
	then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	syncFlags()
	if Jobs.reroll(stateOf(data), index, player.UserId, tierOf(data), stormy()) then
		DataService.markDirty(player)
		send(player, data)
	end
end

function JobService.start()
	-- The client shows its Jobs button from this; publish false too so it can hide.
	ReplicatedStorage:SetAttribute("DailyJobsActive", Flags.enabled("dailyJobs"))
	if not Flags.enabled("dailyJobs") then
		return
	end
	Remotes.get("JobAction").OnServerEvent
		:Connect(function(player: Player, action: unknown, index: unknown)
			if not RateLimit.allow(player, "JobAction") then
				return
			end
			if action == "claim" then
				JobService.claim(player, index)
			elseif action == "reroll" then
				JobService.reroll(player, index)
			elseif action == "open" then
				JobService.refresh(player)
			end
		end)
	Players.PlayerAdded:Connect(function(player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(1)
			end
			JobService.refresh(player)
		end)
	end)
end

return JobService
