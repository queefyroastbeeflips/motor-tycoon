-- Telemetry event table (claude C18): shape, funnel order, privacy and payload validation.
local load = newServer({}, nil)
local T = load("Telemetry")

check(T.privacyClean(), "no field name looks like personal data")
for _, step in T.FUNNEL do
	check(T.EVENTS[step] ~= nil, "funnel step is a declared event: " .. step)
end
check(
	T.FUNNEL[1] == "sessionStart" and T.FUNNEL[2] == "firstDismantle",
	"funnel starts at session start, then first dismantle"
)
for name, def in T.EVENTS do
	check(def.maxPerSession >= 1 and def.maxPerSession <= 50, name .. " has a sane per-session cap")
	check(next(def.fields) ~= nil, name .. " declares at least one field")
	if def.oncePerPlayer then
		check(def.maxPerSession == 1, name .. " is once per player so the cap is 1")
	end
end

local ok = T.build("firstSale", { coins = 120, secondsIn = 300, extra = "dropped" })
check(
	ok ~= nil and ok.coins == 120 and ok.extra == nil,
	"good payload kept, undeclared field dropped"
)
check(T.build("firstSale", { coins = 120 }) == nil, "missing field refused")
check(T.build("firstSale", { coins = "120", secondsIn = 3 }) == nil, "wrong type refused")
check(T.build("firstSale", { coins = 0 / 0, secondsIn = 3 }) == nil, "NaN refused")
check(T.build("firstSale", { coins = math.huge, secondsIn = 3 }) == nil, "infinity refused")
check(
	T.build("firstHaul", { region = string.rep("r", 100), secondsIn = 3 }) == nil,
	"long string refused"
)
check(T.build("firstHaul", { region = "", secondsIn = 3 }) == nil, "empty string refused")
check(T.build("nope", {}) == nil, "unknown event refused")
check(
	T.build(5, {}) == nil and T.build(nil, nil) == nil and T.build("tierUp", "x") == nil,
	"junk arguments refused"
)

-- Season 1 events: valid payloads build, junk is refused.
check(T.build("passClaim", { level = 3, premium = false }) ~= nil, "passClaim builds")
check(T.build("passClaim", { level = 0 / 0, premium = false }) == nil, "passClaim refuses NaN")
check(T.build("crewHire", { crew = 2 }) ~= nil, "crewHire builds")
check(T.build("questDone", { questId = "q1" }) ~= nil, "questDone builds")
check(T.build("questDone", { questId = string.rep("x", 99) }) == nil, "questDone refuses long ids")

-- C148: the payloads the server now sends for funnel steps and session end are valid
check(
	T.build("firstDismantle", { objectId = "tutorial", secondsIn = 12 }) ~= nil,
	"firstDismantle payload"
)
check(T.build("firstHaul", { region = "tutorial", secondsIn = 90 }) ~= nil, "firstHaul payload")
check(
	T.build("firstMachine", { machineId = "tutorial", secondsIn = 300 }) ~= nil,
	"firstMachine payload"
)
check(
	T.build("sessionEnd", { minutes = 14, tier = 1, reason = "left" }) ~= nil,
	"sessionEnd payload"
)

-- C149
check(T.build("tierUp", { tier = 2, hoursPlayed = 1.5 }) ~= nil, "tierUp payload")
check(T.build("contractDone", { tier = 1 }) ~= nil, "contractDone payload")

-- C150
check(T.build("vehicleBought", { vehicleId = "Flatbed", tier = 2 }) ~= nil, "vehicleBought payload")
