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

-- G133: Manifest parity (28 core IDS + 5 Season 1 FEATURE_IDS = 33), ID format validation, zero/empty safety,
-- and IconSheet.SHEET_ID pre-upload fallback/acceptance parity.
local coreCount = 0
for key in Badges.IDS do
	coreCount += 1
	check(
		Badges.FEATURE_IDS[key] == nil,
		"no duplicate badge key between IDS and FEATURE_IDS: " .. key
	)
end
local featureCount = 0
for _ in Badges.FEATURE_IDS do
	featureCount += 1
end
check(coreCount == 28, "Badges.IDS has exactly 28 core badges")
check(featureCount == 5, "Badges.FEATURE_IDS has exactly 5 Season 1 feature badges")

local summary = Badges.readinessSummary()
check(
	summary.total == 33
		and summary.coreCount == 28
		and summary.featureCount == 5
		and summary.populated == 0
		and #summary.missing == 33
		and #summary.invalid == 0,
	"pre-upload Badges readinessSummary reports 28+5=33 missing and 0 invalid"
)

for _, badId in
	{
		0,
		"",
		"   ",
		"0",
		"rbxassetid://0",
		"rbxassetid://",
		"rbxassetid://abc",
		"todo",
		-1,
		1.5,
		0 / 0,
		math.huge,
		nil :: any,
	}
do
	check(Badges.parseId(badId) == nil, "parseId rejects invalid/unset id: " .. tostring(badId))
	check(not Badges.isValidAssetId(badId), "isValidAssetId rejects: " .. tostring(badId))
	check(Badges.formatAssetId(badId) == nil, "formatAssetId rejects: " .. tostring(badId))
end
check(Badges.idFor(nil :: any) == nil and Badges.idFor("") == nil, "idFor(nil/'') returns nil")

check(Badges.parseId(123) == 123, "parseId accepts positive integer")
check(Badges.parseId("456") == 456, "parseId accepts numeric string")
check(Badges.parseId("  rbxassetid://789  ") == 789, "parseId accepts rbxassetid:// string")
check(
	Badges.formatAssetId(120095615441688) == "rbxassetid://120095615441688",
	"formatAssetId formats large numeric badge id"
)
check(
	Badges.isValidAssetId("rbxassetid://9001") and Badges.isValidAssetId(9001),
	"isValidAssetId accepts numeric and rbxassetid:// formats"
)

local savedWelcome = Badges.IDS.welcome
local savedRescuer = Badges.FEATURE_IDS.rescuer
Badges.IDS.welcome = "" :: any
check(Badges.idFor("welcome") == nil, "idFor treats '' as un-uploaded")
Badges.IDS.welcome = "0" :: any
check(Badges.idFor("welcome") == nil, "idFor treats '0' as un-uploaded")
Badges.IDS.welcome = "rbxassetid://0" :: any
check(Badges.idFor("welcome") == nil, "idFor treats 'rbxassetid://0' as un-uploaded")
Badges.IDS.welcome = "rbxassetid://777" :: any
check(Badges.idFor("welcome") == 777, "idFor parses rbxassetid:// in Badges.IDS")
Badges.FEATURE_IDS.rescuer = "888" :: any
check(Badges.idFor("rescuer") == 888, "idFor parses numeric string in Badges.FEATURE_IDS")
local midSummary = Badges.readinessSummary()
check(
	midSummary.populated == 2 and #midSummary.missing == 31,
	"readinessSummary counts populated ids"
)
Badges.IDS.welcome = savedWelcome
Badges.FEATURE_IDS.rescuer = savedRescuer

-- Cross-module parity: BadgeHelper & IconSheet cover all 33 badges, and IconSheet.SHEET_ID handles 0/""/valid IDs.
local BadgeHelper = load("BadgeHelper")
local IconSheet = load("IconSheet")
local fullOk, fullMissing = BadgeHelper.hasFullCoverage()
check(fullOk and fullMissing == nil, "BadgeHelper full coverage matches Badges.IDS + FEATURE_IDS")
for key in Badges.IDS do
	check(IconSheet.hasBadge(key), "IconSheet covers core badge " .. key)
end
for key in Badges.FEATURE_IDS do
	check(IconSheet.hasBadge(key), "IconSheet covers feature badge " .. key)
end

check(not IconSheet.hasSheetId(), "IconSheet.SHEET_ID starts unset")
check(IconSheet.resolvedSheetId() == nil, "IconSheet.resolvedSheetId() is nil initially")
check(
	not IconSheet.hasBadge(nil :: any) and not IconSheet.hasTile(nil :: any),
	"IconSheet nil-safe"
)

do
	local created: { [string]: any } = {}
	local savedNew = (Instance :: any).new
	local savedV2New = (Vector2 :: any).new
	local savedSheetId = IconSheet.SHEET_ID;
	(Instance :: any).new = function(_cls: string)
		local obj: any = {}
		return setmetatable(obj, {
			__newindex = function(t, k, v)
				rawset(t, k, v)
				if k == "Name" and type(v) == "string" then
					created[v] = t
				end
			end,
			__index = function()
				return nil
			end,
		})
	end
	(Vector2 :: any).new = function(vx: number?, vy: number?)
		return { X = vx or 0, Y = vy or 0 }
	end

	local ok, err = pcall(function()
		local parent = Instance.new("Frame")
		for _, unsetId in { "", "   ", 0 :: any, "0", "rbxassetid://0", "bad", nil :: any } do
			created = {}
			IconSheet.SHEET_ID = unsetId
			check(
				not IconSheet.hasSheetId() and IconSheet.resolvedSheetId() == nil,
				"IconSheet rejects unset/invalid SHEET_ID: " .. tostring(unsetId)
			)
			IconSheet.createIconBadge(
				parent,
				"Coins",
				44,
				UDim2.fromOffset(0, 0),
				Color3.new(1, 1, 1)
			)
			check(
				created.SheetIcon.Visible == false
					and created.SheetIcon.Image == ""
					and created.FallbackTag.Visible == true,
				"createIconBadge falls back to glyph for unset/zero SHEET_ID: " .. tostring(unsetId)
			)
		end

		for _, validId in { 987654 :: any, "987654", " rbxassetid://987654 " } do
			created = {}
			IconSheet.SHEET_ID = validId
			check(
				IconSheet.hasSheetId() and IconSheet.resolvedSheetId() == "rbxassetid://987654",
				"IconSheet accepts and normalizes valid SHEET_ID: " .. tostring(validId)
			)
			IconSheet.createIconBadge(
				parent,
				"Coins",
				44,
				UDim2.fromOffset(0, 0),
				Color3.new(1, 1, 1)
			)
			check(
				created.SheetIcon.Visible == true
					and created.SheetIcon.Image == "rbxassetid://987654"
					and created.FallbackTag.Visible == false,
				"createIconBadge renders SheetIcon for valid SHEET_ID: " .. tostring(validId)
			)
		end
	end)

	IconSheet.SHEET_ID = savedSheetId;
	(Instance :: any).new = savedNew;
	(Vector2 :: any).new = savedV2New
	if not ok then
		error(err)
	end
end
