--!strict
-- TimeTrialService (C92, flag timeTrials): server-side start/finish for time trials. No remote yet; the client lane
-- calls these through a request line in AI_LANES. Best times and the daily reward use data.stats (free dict).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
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

local function rootPos(player: Player): (number?, number?)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position.X, root.Position.Z
	end
	return nil
end

-- C156: the remote handler. Validates shape, rate limit and (for start) distance to the start line.
function TimeTrialService.action(player: Player, action: unknown, id: unknown)
	if not Flags.enabled("timeTrials") or not RateLimit.allow(player, "TrialAction") then
		return
	end
	local px, pz = rootPos(player)
	if not px or not pz then
		return
	end
	if action == "start" and type(id) == "string" then
		local trial = TrialRuns.get(id)
		if trial and math.sqrt((px - trial.startX) ^ 2 + (pz - trial.startZ) ^ 2) <= 60 then
			if TimeTrialService.begin(player, id) then
				player:SetAttribute("TrialLast", trial.name .. ": go!")
			end
		end
	elseif action == "finish" then
		local run = runs[player]
		local secs = TimeTrialService.finish(player, px, pz)
		local trial = run and TrialRuns.get(run.id)
		if secs and trial then
			player:SetAttribute(
				"TrialLast",
				string.format(
					"%s: %.1fs%s",
					trial.name,
					secs,
					if secs <= trial.par then " - par beaten" else ""
				)
			)
		else
			player:SetAttribute("TrialLast", "Trial not finished - start again")
		end
	end
end

function TimeTrialService.start()
	Remotes.get("TrialAction").OnServerEvent
		:Connect(function(player: Player, action: unknown, id: unknown)
			TimeTrialService.action(player, action, id)
		end)
	game:GetService("Players").PlayerRemoving:Connect(function(p: Player)
		runs[p] = nil
		lastStart[p] = nil
	end)
end

return TimeTrialService
