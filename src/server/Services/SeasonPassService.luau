--!strict
-- SeasonPassService (C102, flag seasonPass): server XP, weekly cap with catch-up, level-ups and claims.
-- State in data.stats: passXp (total), passEarned (XP counted against the cap), passClaim_<track>_<level> flags.
-- Premium is true only when data.stats.passPremium == 1, which only a receipt handler may set (not built here).
-- Claim pays coins through Ledger.source and Bolts through Bolts.add; cosmetics are discovery keys pass1_<track>_<level>.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local Bolts = require(script.Parent.Bolts)
local NotifyService = require(script.Parent.NotifyService)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local SeasonPass = require(ReplicatedStorage.Shared.Config.SeasonPass)

local SeasonPassService = {}

SeasonPassService.SEASON_START = 1797206400 + 259200 -- a Monday 00:00 UTC; the owner sets the real launch

local function num(v: any): number
	return if type(v) == "number" then v else 0
end

-- C112: display attributes for the pass screen. PassClaims is a comma list like "f1,f2,p1".
function SeasonPassService.publish(player: Player, now: number?)
	if not Flags.enabled("seasonPass") then
		return
	end
	local data: any = DataService.get(player)
	if not data then
		return
	end
	local t = now or os.time()
	local claims = {}
	for level = 1, SeasonPass.MAX_LEVEL do
		if data.stats["passClaim_free_" .. level] then
			table.insert(claims, "f" .. level)
		end
		if data.stats["passClaim_premium_" .. level] then
			table.insert(claims, "p" .. level)
		end
	end
	local xp = num(data.stats.passXp)
	local weeks = SeasonPass.weeksIn(t, SeasonPassService.SEASON_START)
	player:SetAttribute("PassOn", true)
	player:SetAttribute("PassXp", xp)
	player:SetAttribute("PassLevel", SeasonPass.levelFor(xp))
	player:SetAttribute("PassPremium", num(data.stats.passPremium) == 1)
	player:SetAttribute("PassClaims", table.concat(claims, ","))
	player:SetAttribute("PassTier", Tiers.of(data.unlocks))
	player:SetAttribute(
		"PassRoom",
		SeasonPass.room(t, SeasonPassService.SEASON_START, num(data.stats.passEarned))
	)
	player:SetAttribute("PassWeekEnds", SeasonPassService.SEASON_START + weeks * SeasonPass.WEEK)
end

function SeasonPassService.addXp(player: Player, event: string, now: number?): number
	if not Flags.enabled("seasonPass") then
		return 0
	end
	local data: any = DataService.get(player)
	if not data then
		return 0
	end
	local t = now or os.time()
	local earned = num(data.stats.passEarned)
	local gain = SeasonPass.grant(event, SeasonPass.room(t, SeasonPassService.SEASON_START, earned))
	if gain <= 0 then
		return 0
	end
	local before = SeasonPass.levelFor(num(data.stats.passXp))
	data.stats.passEarned = earned + gain
	data.stats.passXp = num(data.stats.passXp) + gain
	local after = SeasonPass.levelFor(data.stats.passXp)
	if after > before then
		NotifyService.send(player, "Pass level " .. after)
	end
	DataService.markDirty(player)
	SeasonPassService.publish(player, t)
	return gain
end

-- Claim one level on a track. Returns (ok, reason). Idempotent: a second claim pays nothing.
function SeasonPassService.claim(player: Player, level: number, track: string): (boolean, string)
	if not Flags.enabled("seasonPass") then
		return false, "off"
	end
	local data: any = DataService.get(player)
	if
		not data
		or (track ~= "free" and track ~= "premium")
		or type(level) ~= "number"
		or level ~= math.floor(level)
	then
		return false, "bad"
	end
	if
		level < 1
		or level > SeasonPass.MAX_LEVEL
		or SeasonPass.levelFor(num(data.stats.passXp)) < level
	then
		return false, "level"
	end
	local premium = track == "premium"
	if premium and num(data.stats.passPremium) ~= 1 then
		return false, "premium"
	end
	local flag = "passClaim_" .. track .. "_" .. level
	if data.stats[flag] then
		return false, "claimed"
	end
	data.stats[flag] = 1
	data.discoveries["pass1_" .. track .. "_" .. level] = true
	if not premium then
		local coins = SeasonPass.coinReward(level, Tiers.of(data.unlocks))
		if coins > 0 then
			Ledger.source(player, "season_pass", coins)
		end
	end
	local bolts = SeasonPass.boltReward(level, premium)
	if bolts > 0 then
		Bolts.add(player, bolts)
	end
	DataService.markDirty(player)
	SeasonPassService.publish(player)
	pcall(function() -- log-only telemetry, never blocks a claim
		require(script.Parent.TelemetryService).report(
			player,
			"passClaim",
			{ level = level, premium = premium }
		)
	end)
	return true, "ok"
end

function SeasonPassService.start()
	pcall(function()
		Remotes.get("PassAction").OnServerEvent
			:Connect(function(player: Player, action: unknown, level: unknown, track: unknown)
				if not RateLimit.allow(player, "PassAction") then
					return
				end
				if action == "claim" and type(level) == "number" and type(track) == "string" then
					SeasonPassService.claim(player, level, track)
				end
				SeasonPassService.publish(player)
			end)
	end)
	game:GetService("Players").PlayerAdded:Connect(function(p: Player)
		task.spawn(function()
			while p.Parent and not DataService.get(p) do
				task.wait(1)
			end
			pcall(SeasonPassService.publish, p)
		end)
	end)
end

return SeasonPassService
