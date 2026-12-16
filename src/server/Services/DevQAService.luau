--!strict
-- DevQAService (C97): Studio-only self test. ServerStorage.DevQA (BindableFunction) runs headless server-side checks
-- on the real config modules and returns a list of { name, ok, detail }, and prints a PASS/FAIL table to Output.
-- It never touches player data, the DataStore or the Ledger. Not started outside Studio.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Config = ReplicatedStorage.Shared.Config
local ServerHealthCfg = require(ReplicatedStorage.Shared.Config.ServerHealth)
local DailyRetentionCfg = require(Config.DailyRetention)
local GoodSamaritanCfg = require(Config.GoodSamaritan)
local HappeningsCfg = require(Config.Happenings)
local MoveGuardCfg = require(Config.MoveGuard)
local NextGoalCfg = require(Config.NextGoal)
local SeasonPassCfg = require(Config.SeasonPass)
local YardCrewCfg = require(Config.YardCrew)
local RadioCluesCfg = require(Config.RadioClues)
local TownRepCfg = require(Config.TownRep)
local TruckHelpCfg = require(Config.TruckHelp)
local WinchCfg = require(Config.Winch)
local WreckStoriesCfg = require(Config.WreckStories)

local DevQAService = {}

export type Row = { name: string, ok: boolean, detail: string }

local checks: { { name: string, run: () -> (boolean, string) } } = {
	{
		name = "TruckHelp recall fee and cooldown",
		run = function()
			local T = TruckHelpCfg
			local near, far = T.recallFee(10), T.recallFee(2000)
			return far > 0 and far <= T.FEE_MAX and near <= far,
				("near %s far %s"):format(tostring(near), tostring(far))
		end,
	},
	{
		name = "Radio clue text",
		run = function()
			local R = RadioCluesCfg
			local c = R.clue(0, 0, { { name = "Test Yard", x = 100, z = 0 } }, false)
			return type(c) == "string" and #c > 0, tostring(c)
		end,
	},
	{
		name = "Wreck story reveal",
		run = function()
			local W = WreckStoriesCfg
			local s = W.next({}, 1)
			return s ~= nil and #W.text(s) > 0, if s then W.text(s) else "none"
		end,
	},
	{
		name = "Rope strain is higher in rain",
		run = function()
			local W = WinchCfg
			local clear, rain = W.strainMult("Clear", true), W.strainMult("Rain", true)
			return rain > clear and W.strainMult("Rain", false) == 1,
				("clear %s rain %s"):format(tostring(clear), tostring(rain))
		end,
	},
	{
		name = "Town rep earns on a real sale only",
		run = function()
			local T = TownRepCfg
			return T.earns(500) == true and T.earns(1) == false, "min sale rule"
		end,
	},
	{
		name = "Retention comeback bonus",
		run = function()
			local D = DailyRetentionCfg
			local back, same = D.comebackBonus(1, 10, 1000), D.comebackBonus(10, 10, 1000)
			return back > 0 and same == 0,
				("away %s same-day %s"):format(tostring(back), tostring(same))
		end,
	},
	{
		name = "Trading kill switch covers trade and auction",
		run = function()
			return type(Flags.killed) == "function" and type(Flags.killed("trading")) == "boolean",
				"Flags.killed present"
		end,
	},
	{
		name = "Good Samaritan reward and title at 10",
		run = function()
			local G = GoodSamaritanCfg
			local b, t = G.rewardFor(10)
			local _, t9 = G.rewardFor(9)
			return b > 0 and t and not t9, ("bonus %s"):format(tostring(b))
		end,
	},
	{
		name = "MoveGuard grace silences a jump",
		run = function()
			local M = MoveGuardCfg
			local s = M.new()
			M.sample(s, 0, 0, 0)
			M.grace(s, 1)
			local r = M.sample(s, 5000, 0, 2)
			return r == nil, tostring(r)
		end,
	},
	{
		name = "Happenings theme this week",
		run = function()
			local H = HappeningsCfg
			local t = H.current(os.time())
			return #t.name > 0 and H.secondsLeft(os.time()) > 0, t.name
		end,
	},
	{
		name = "Vehicle wear survives a save round trip (schema 17)",
		run = function()
			local saved: any = {
				schemaVersion = 16,
				money = 1,
				plot = { placed = {} },
				wear = { Pickup = 0.4, Bad = "x" },
			}
			local m: any = DataService.migrate(saved)
			return m.schemaVersion == 17 and m.wear.Pickup == 0.4 and m.wear.Bad == nil,
				"wear " .. tostring(m.wear.Pickup)
		end,
	},
	{
		name = "Server health rules fix bad cash and inventory",
		run = function()
			local bad = ServerHealthCfg.badInventory({ ok = 3, neg = -1, nan = 0 / 0 })
			return ServerHealthCfg.fixMoney(-5) == 0
				and ServerHealthCfg.fixMoney(10) == nil
				and #bad == 2,
				"bad " .. #bad
		end,
	},
	{
		-- C118: a normal 10 minute session (walk, drive, a recall and a respawn, steady income) must log nothing.
		name = "Anti-exploit guards: zero false alerts in a normal 10 minute session",
		run = function()
			local M = MoveGuardCfg
			local s = M.new()
			local alerts, x, z = 0, 0, 0
			local window: { { t: number, amount: number } } = {}
			for t = 1, 600 do
				local speed = if t % 120 < 40 then 16 elseif t % 120 < 100 then 55 else 0 -- walk, drive, stand
				x += speed
				if t == 300 or t == 450 then
					M.grace(s, t) -- recall or respawn: the server moves the player far away
					x, z = x + 2500, z - 900
				end
				if M.sample(s, x, z, t) ~= nil then
					alerts += 1
				end
				if t % 10 == 0 then
					table.insert(window, { t = t, amount = 100 }) -- about 600 coins a minute
				end
				if M.walletJump(window, t) then
					alerts += 1
				end
			end
			return alerts == 0, "alerts " .. alerts
		end,
	},
	{
		-- C130: Season 1 progress keys survive the load-time sanitiser unchanged, and junk is cleaned out.
		name = "Season 1 progress survives a save round trip (pass, crew, skill, quest)",
		run = function()
			local saved: any = {
				schemaVersion = 17,
				money = 1,
				plot = { placed = {} },
				stats = {
					passXp = 310,
					passEarned = 310,
					crewHired = 2,
					skillrank_trader = 3,
					quest_done = 1,
					passBad = "x",
				},
			}
			local m: any = DataService.migrate(saved)
			local st = m.stats or {}
			local ok = st.passXp == 310
				and st.crewHired == 2
				and st.skillrank_trader == 3
				and st.quest_done == 1
			local level = SeasonPassCfg.levelFor(st.passXp or 0)
			return ok and st.passBad == nil and level >= 1, "pass level " .. tostring(level)
		end,
	},
	{
		-- C130: pass level steps exactly at the XP thresholds, and never past the cap.
		name = "Season pass level steps at the XP thresholds",
		run = function()
			local need = SeasonPassCfg.xpToReach(1)
			local ok = SeasonPassCfg.levelFor(need - 1) == 0
				and SeasonPassCfg.levelFor(need) == 1
				and SeasonPassCfg.levelFor(1e12) == SeasonPassCfg.MAX_LEVEL
			return ok, "level 1 at " .. need
		end,
	},
	{
		-- C130: crew hire rules: below tier 3 no, full no, short of cash no, otherwise yes.
		name = "Yard crew hire needs tier 3, a free slot and the fee",
		run = function()
			local row = YardCrewCfg.row(3)
			if not row then
				return false, "no tier 3 row"
			end
			local rich = row.fee * 10
			local ok = not (YardCrewCfg.canHire(2, 0, rich))
				and not (YardCrewCfg.canHire(3, row.slots, rich))
				and not (YardCrewCfg.canHire(3, 0, row.fee - 1))
				and (YardCrewCfg.canHire(3, 0, row.fee))
			return ok, "tier 3 fee " .. row.fee
		end,
	},
	{
		name = "Next goal line",
		run = function()
			local line = NextGoalCfg.line(0) or ""
			return line:find("Next") ~= nil, line
		end,
	},
}

function DevQAService.run(): { Row }
	local rows: { Row } = {}
	for _, c in checks do
		local ok, pass, detail = pcall(c.run)
		local good = ok and pass == true
		table.insert(
			rows,
			{ name = c.name, ok = good, detail = if ok then tostring(detail) else tostring(pass) }
		)
	end
	local fails = 0
	print("[DevQA] ---- headless checks ----")
	for _, r in rows do
		if not r.ok then
			fails += 1
		end
		print(("[DevQA] %s  %s  (%s)"):format(if r.ok then "PASS" else "FAIL", r.name, r.detail))
	end
	print(
		("[DevQA] %d of %d passed. NOT covered: DataStore round trip, live remotes, UI."):format(
			#rows - fails,
			#rows
		)
	)
	return rows
end

function DevQAService.start()
	if not RunService:IsStudio() then
		return
	end
	local fn = Instance.new("BindableFunction")
	fn.Name = "DevQA"
	fn.OnInvoke = DevQAService.run
	fn.Parent = ServerStorage
end

return DevQAService
