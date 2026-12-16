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
local SeasonPass = require(ReplicatedStorage.Shared.Config.SeasonPass)

local SeasonPassService = {}

SeasonPassService.SEASON_START = 1797206400 + 259200 -- a Monday 00:00 UTC; the owner sets the real launch

local function num(v: any): number
	return if type(v) == "number" then v else 0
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
	return true, "ok"
end

return SeasonPassService
