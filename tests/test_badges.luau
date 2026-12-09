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
