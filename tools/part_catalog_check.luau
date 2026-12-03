-- Paste into the Studio command bar (or load it there). Checks Config/PartCatalog, prints PASS or FAIL lines.
local C = require(game.ReplicatedStorage.Shared.Config.PartCatalog:Clone())
local fails = 0
local function check(ok, name)
	if not ok then
		fails += 1
		warn("[PartCheck] FAIL " .. name)
	end
end
local N = 200000
for tier, odds in C.ODDS do
	local rng, seen, sum = Random.new(1234), { 0, 0, 0, 0, 0 }, 0
	for _, chance in odds do
		sum += chance
	end
	check(math.abs(sum - 100) < 1e-6, tier .. " odds add to 100")
	for _ = 1, N do
		local r = C.rollRarity(tier, 0, rng)
		seen[r] += 1
	end
	for i, chance in odds do
		local expected = N * chance / 100
		-- 5 percent relative, or 4 standard deviations for the very rare rows
		check(
			math.abs(seen[i] - expected) <= math.max(expected * 0.05, 4 * math.sqrt(expected)),
			`{tier} rarity {i}: {seen[i]} vs {expected}`
		)
	end
end
local rng, rare = Random.new(7), 0
for _ = 1, N do
	if C.rollRarity("A", C.PITY_STRIPS, rng) == 3 then
		rare += 1
	end
end
check(rare / N > 0.036 and rare / N < 0.045, "pity rare rate " .. rare / N)
local a, b = Random.new(99), Random.new(99)
for _ = 1, 1000 do
	check(C.rollRarity("C", 0, a) == C.rollRarity("C", 0, b), "seeded repeat")
	check(C.rollCondition(a) == C.rollCondition(b), "seeded condition repeat")
end
for _, class in C.CLASSES do
	for _, id in class.parts do
		check(C.byId[id] ~= nil, "unknown part " .. id)
	end
end
local ev, rr = 0, Random.new(5)
for _ = 1, 20000 do
	for _, id in C.CLASSES.Sedan.parts do
		ev += C.value(id, C.rollRarity("A", 0, rr), C.rollCondition(rr))
	end
end
ev /= 20000
check(ev > 70 and ev < 80, "sedan tier A expected value " .. ev)
check(C.value("nope", 1, 1) == 0 and C.value("sedan_hood", 9, 1) == 0, "bad input pays 0")
check(C.nextPity(10, 2) == 11 and C.nextPity(10, 3) == 0, "pity counter")
print(string.format("[PartCheck] done, %d failures, sedan EV %.1f, pity rare %.4f", fails, ev, rare / N))
