-- Badges (LAUNCH_SPECS L6): a badge with no Roblox id is skipped; every event maps to a known badge key.
local load = newServer({}, nil)
local Badges, Objectives = load("Badges"), load("Objectives")

check(
	Badges.idFor("welcome") == nil or (Badges.idFor("welcome") :: number) > 0,
	"id 0 means not created"
)
check(Badges.idFor("no_such_badge") == nil, "unknown key is skipped")
local saved = Badges.IDS.welcome
Badges.IDS.welcome = 123
check(Badges.idFor("welcome") == 123, "a filled-in id is used")
Badges.IDS.welcome = saved

local objectiveIds = {}
for _, o in Objectives do
	objectiveIds[o.id] = true
end
for objective, key in Badges.OBJECTIVE do
	check(objectiveIds[objective] == true, objective .. " is a real objective")
	check(Badges.IDS[key] ~= nil, key .. " is a badge key")
end
for _, key in Badges.WRECK do
	check(Badges.IDS[key] ~= nil, key .. " is a badge key")
end
for tier = 1, 5 do
	check(Badges.IDS["tier_" .. tier] ~= nil, "tier " .. tier .. " badge")
end
for _, key in { "full_load", "team_player", "week_warrior", "rush_hour" } do
	check(Badges.IDS[key] ~= nil, key .. " is a badge key")
end

-- BadgeAwardService.award: tried once per key per session, skips unfilled ids, never errors the caller.
do
	local calls = {}
	local fail = false
	local loadSvc = newServer({}, {
		BadgeService = {
			AwardBadge = function(_, userId, id)
				table.insert(calls, { userId, id })
				if fail then
					error("service down")
				end
				return true
			end,
		},
		Players = {
			PlayerAdded = { Connect = function() end },
			PlayerRemoving = { Connect = function() end },
		},
	})
	local Service = loadSvc("BadgeAwardService")
	local Cfg = loadSvc("Badges")
	local ids = Cfg.IDS
	local savedWelcome, savedFull = ids.welcome, ids.full_load
	ids.welcome, ids.full_load = 111, 0
	local p: any = { UserId = 7, Parent = {} }
	local realSpawn = task.spawn
	task.spawn = function(f: any, ...)
		f(...)
	end

	Service.award(p, "welcome")
	check(
		#calls == 1 and calls[1][1] == 7 and calls[1][2] == 111,
		"award calls the service with user and badge id"
	)
	Service.award(p, "welcome")
	check(#calls == 1, "same key again in a session is not retried")
	Service.award(p, "full_load")
	Service.award(p, "no_such_badge")
	check(#calls == 1, "id 0 and unknown keys are skipped")
	fail = true
	ids.full_load = 222
	local ok = pcall(Service.award, p, "full_load")
	check(ok, "a failing badge call never errors the caller")
	check(#calls == 3, "a failing first try is retried once after the wait: " .. #calls)

	-- Retry succeeds when the service recovers during the 10 s wait.
	local realWait = task.wait
	local waited = 0
	task.wait = function(t: any)
		waited = t
		fail = false
		return t
	end
	ids.welcome = 333
	local before = #calls
	fail = true
	Service.award(p, "welcome_retry_probe")
	check(#calls == before, "unknown key does not call the service")
	ids.full_load = 0
	p.Parent = {}
	local q: any = { UserId = 8, Parent = {} }
	Service.award(q, "welcome")
	check(
		waited == 10 and #calls == before + 2,
		"retry waits 10 s and the second call goes through"
	)

	-- A player who left during the wait is not retried.
	local r: any = { UserId = 9, Parent = {} }
	fail = true
	task.wait = function(t: any)
		r.Parent = nil
		return t
	end
	before = #calls
	Service.award(r, "welcome")
	check(#calls == before + 1, "player gone during the wait: no second attempt")

	-- Retry cap exhausted: both tries fail -> exactly two calls, one warning, no error, and the same key is never
	-- tried again this session (no double award, no endless loop).
	local realWarn = warn
	local warnings: { string } = {}
	warn = function(...: any)
		table.insert(warnings, table.concat({ ... }, " "))
	end
	local waits = 0
	task.wait = function(t: any)
		waits += 1
		return t
	end
	local s2: any = { UserId = 10, Parent = {} }
	ids.welcome = 444
	fail = true
	before = #calls
	local fine = pcall(Service.award, s2, "welcome")
	check(fine, "exhausted retries never error the caller")
	check(
		#calls == before + 2 and waits == 1,
		"gives up after one retry: calls " .. (#calls - before)
	)
	check(
		#warnings == 1 and string.find(warnings[1], "444", 1, true) ~= nil,
		"logs exactly once, naming the badge id"
	)
	Service.award(s2, "welcome")
	Service.award(s2, "welcome")
	check(
		#calls == before + 2 and #warnings == 1,
		"a given-up key is not tried or logged again this session"
	)
	-- an unrelated key and another player are unaffected
	local s3: any = { UserId = 11, Parent = {} }
	Service.award(s3, "welcome")
	check(
		#calls == before + 4 and #warnings == 2,
		"another player gets their own two tries and own warning"
	)
	warn = realWarn
	task.wait = realWait
	task.spawn = realSpawn
	ids.welcome, ids.full_load = savedWelcome, savedFull
end

-- C107: feature events map to real badge keys; local keys are distinct.
for event, key in Badges.FEATURE do
	check(Badges.FEATURE_IDS[key] ~= nil, event .. " maps to a badge key")
	check(Badges.localKey(key) == "ach_" .. key, "local key for " .. key)
end
