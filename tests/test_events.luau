-- EventParticipation and Events config (claude C26): once-per-event payout, stale records ignored, bonus math and caps.
local load = newServer({}, nil)
local P = load("EventParticipation")
local Events = load("Events")
local a: any, b: any = { Name = "a" }, { Name = "b" }

P.record("CargoSpill", a)
local none = P.take("CargoSpill")
check(next(none) == nil, "record before reset (no running event) is ignored")

P.reset("CargoSpill")
P.record("CargoSpill", a)
P.record("CargoSpill", a)
P.record("CargoSpill", b)
P.record("HighwayPileup", a)
local got = P.take("CargoSpill")
check(got[a] == 2 and got[b] == 1, "counts per player")
check(next(P.take("CargoSpill")) == nil, "second take is empty: payout happens once")
P.record("CargoSpill", a)
check(next(P.take("CargoSpill")) == nil, "late record after the event ended is dropped")
P.reset("CargoSpill")
check(next(P.take("CargoSpill")) == nil, "a new run starts empty")

check(P.bonusFor(0) == 0 and P.bonusFor(-3) == 0, "nobody, no bonus")
check(
	P.bonusFor(1) == 100 and P.bonusFor(2) == 150 and P.bonusFor(3) == 200,
	"100 + 50 per extra player"
)
check(P.bonusFor(7) == 400 and P.bonusFor(50) == 400, "capped at 400")

local count = 0
for id, def in Events do
	if type(def) == "table" then
		count += 1
		check(
			type(def.durationSeconds) == "number"
				and def.durationSeconds > 0
				and def.durationSeconds < 3600,
			id .. " duration sane"
		)
		check(
			type(def.clue) == "string" and (#def.clue > 0 or def.enabledAtLaunch == false),
			id .. " has a clue unless disabled"
		)
		check(type(def.displayName) == "string" and #def.displayName > 0, id .. " has a name")
	end
end
check(count >= 5, "five events configured: " .. count)

-- C185 results line
check(
	P.resultLine("Cargo Spill", 3, 200) == "Cargo Spill done: 3 players, +$200 each",
	"result line"
)
check(P.resultLine("Cargo Spill", 1, 100) == "Cargo Spill done: 1 player, +$100 each", "singular")
check(P.resultLine("Cargo Spill", 0, 0) == "Cargo Spill done: nobody joined", "nobody")
