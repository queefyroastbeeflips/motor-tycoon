-- Help flare rules (claude C21).
local load = newServer({}, nil)
local F = load("Flare")

check(F.reason({ stuck = true, flipped = true, bedFull = true }) == "mud", "mud wins")
check(
	F.reason({ stuck = false, flipped = true, bedFull = true }) == "flipped",
	"flipped before bed full"
)
check(F.reason({ stuck = false, flipped = false, bedFull = true }) == "bedFull", "bed full")
check(F.reason({ stuck = false, flipped = false, bedFull = false }) == "needHand", "fallback")
for _, r in { "mud", "flipped", "bedFull", "needHand" } do
	check(table.find(F.REASONS, r) ~= nil, "reason listed: " .. r)
end

check(F.canFire(nil, 0, false) == true, "first flare allowed")
check(F.canFire(100, 100 + F.COOLDOWN - 1, false) == false, "cooldown holds")
check(F.canFire(100, 100 + F.COOLDOWN, false) == true, "cooldown boundary allows")
check(F.canFire(nil, 0, true) == false, "one active flare at a time")
check(F.askerEligible(false, 40) == false, "a moving player cannot flare")
check(
	F.askerEligible(false, 0) == true and F.askerEligible(true, 40) == true,
	"stationary or stuck can"
)
check(F.askerEligible(false, 0 / 0) == false, "NaN speed refused")
check(F.expired(0, F.EXPIRE - 1) == false and F.expired(0, F.EXPIRE) == true, "expiry boundary")

check(F.isRescuer(2, 1, F.MIN_PRESENCE) == true, "20 s counts")
check(F.isRescuer(2, 1, F.MIN_PRESENCE - 0.1) == false, "19.9 s does not")
check(F.isRescuer(1, 1, 999) == false, "asker cannot rescue self")
check(F.isRescuer(2, 1, 0 / 0) == false, "NaN presence refused")

check(
	F.pay(1) == 100 and F.pay(4) == 400 and F.pay(0) == 100 and F.pay(99) == 500,
	"pay is 100 x tier, clamped 1-5"
)

local paid = {}
for i = 1, F.PAID_PER_HOUR do
	paid[i] = i * 10
end
local ok, why = F.canPay(paid, {}, 100)
check(ok == false and why == "hourly", "hourly cap of paid rescues")
ok = F.canPay(paid, {}, 3700)
check(ok == true, "cap clears after an hour")
ok, why = F.canPay({}, { 50 }, 60)
check(ok == false and why == "pair", "same pair once a day")
check(F.canPay({}, { 50 }, 50 + 86400) == true, "pair allowed after a day")

check(
	F.mentorRank(4) == 0
		and F.mentorRank(5) == 1
		and F.mentorRank(25) == 2
		and F.mentorRank(100) == 3,
	"mentor ranks"
)
check(
	F.countsForMentor(4, 2) == true
		and F.countsForMentor(3, 2) == false
		and F.countsForMentor(5, 3) == false,
	"mentor tier rule"
)
check(F.samaritan(9) == false and F.samaritan(10) == true, "Good Samaritan at 10")
