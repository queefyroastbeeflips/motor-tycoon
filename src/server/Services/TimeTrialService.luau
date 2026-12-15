--!strict
-- TimeTrialService (C92, flag timeTrials): server-side start/finish for time trials. No remote yet; the client lane
-- calls these through a request line in AI_LANES. Best times and the daily reward use data.stats (free dict).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local TrialRuns = require(ReplicatedStorage.Shared.Config.TrialRuns)

local TimeTrialService = {}

local runs: { [Player]: { id: string, at: number } } = {}
local lastStart: { [Player]: number } = {}

function TimeTrialService.begin(player: Player, id: string, now: number?): boolean
	if not Flags.enabled("timeTrials") or not TrialRuns.get(id) then
		return false
	end
	local t = now or os.clock()
	if lastStart[player] and t - lastStart[player] < TrialRuns.COOLDOWN then
		return false
	end
	lastStart[player] = t
	runs[player] = { id = id, at = t }
	return true
end

-- Returns seconds on a valid finish, nil otherwise.
function TimeTrialService.finish(player: Player, px: number, pz: number, now: number?): number?
	local run = runs[player]
	runs[player] = nil
	local trial = run and TrialRuns.get(run.id)
	if not run or not trial then
		return nil
	end
	local ok, secs, beat = TrialRuns.judge(trial, run.at, now or os.clock(), px, pz)
	if not ok then
		return nil
	end
	local data = DataService.get(player)
	if data then
		local key = "trial_" .. trial.id
		local best = data.stats[key]
		if best == nil or secs < best then
			data.stats[key] = secs
			DataService.markDirty(player)
		end
		local dayKey = "trialpaid_" .. trial.id
		local day = math.floor(os.time() / 86400)
		if beat and data.stats[dayKey] ~= day then
			data.stats[dayKey] = day
			Ledger.source(player, "trial", TrialRuns.REWARD)
		end
	end
	return secs
end

function TimeTrialService.start()
	game:GetService("Players").PlayerRemoving:Connect(function(p: Player)
		runs[p] = nil
		lastStart[p] = nil
	end)
end

return TimeTrialService
