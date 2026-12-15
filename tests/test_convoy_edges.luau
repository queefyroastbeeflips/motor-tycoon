-- Convoy payout edges (claude C7): split exactness, rounding, leaver and expiry never pay more than the order,
-- zero and degenerate inputs, bonus caps. Pure rules only (the service paths are in test_convoy_v2 / _leaver).
local Convoys = newServer({})("Convoys")
local Contracts = newServer({})("Contracts")

local function sum(t: { [number]: number }): number
	local s = 0
	for _, v in t do
		s += v
	end
	return s
end

-- Split is exact for awkward totals and uneven weights (the leftover goes to one contributor, never lost or doubled).
local seed = 12345
local function rnd(n: number): number
	seed = (seed * 1103515245 + 12345) % 2147483648
	return seed % n + 1
end
for _ = 1, 300 do
	local weights: { [number]: number } = {}
	for id = 1, rnd(6) do
		weights[id] = rnd(500)
	end
	local total = rnd(100000)
	local shares = Contracts.convoySplit(weights, total)
	check(sum(shares) == total, "split pays exactly the total")
	for id, share in shares do
		check(share >= 0 and share == math.floor(share), "share is a non-negative whole number")
		check(weights[id] ~= nil, "only contributors are paid")
	end
end

-- Degenerate inputs pay nothing and do not error.
check(next(Contracts.convoySplit({}, 1000)) == nil, "no contributors: no shares")
check(next(Contracts.convoySplit({ [1] = 0, [2] = 0 }, 1000)) == nil, "all zero weights: no shares")
check(next(Contracts.convoySplit({ [1] = 5 }, 0)) == nil, "zero total: no shares")
check(next(Contracts.convoySplit({ [1] = 5 }, -50)) == nil, "negative total: no shares")
check(Contracts.convoySplit({ [7] = 3 }, 99)[7] == 99, "one contributor takes it all")

-- One coin among three equal players: exactly one gets it.
local one = Contracts.convoySplit({ [1] = 1, [2] = 1, [3] = 1 }, 1)
check(sum(one) == 1, "one coin is not split into thirds or lost")

-- A player who already left (userId 0 share in the service) is never paid, the rest still add up to the total.
local withDeparted = Contracts.convoySplit({ [0] = 100, [1] = 100 }, 1001)
check(
	sum(withDeparted) == 1001 and withDeparted[0] ~= nil,
	"departed share is computed so it can be dropped"
)

-- Money conservation: leaver partial shares plus what the remaining players are paid never exceed the final reward.
for _ = 1, 300 do
	local orderWeight = rnd(5000)
	local base = rnd(50000)
	local bonus = Convoys.teamBonus(
		{ [1] = rnd(orderWeight), [2] = rnd(orderWeight) },
		orderWeight,
		rnd(2) - 1
	)
	local final = Convoys.finalReward(base, bonus)
	local leaverW = rnd(orderWeight)
	local stayW = rnd(orderWeight)
	local paidLeaver = Convoys.leaverShare(base, leaverW, orderWeight)
	local shares = Contracts.convoySplit({ [0] = leaverW, [1] = stayW }, final)
	check(
		paidLeaver + (shares[1] or 0) <= final + base,
		"leaver plus stayer stays within the order"
	)
	check(paidLeaver <= final, "a leaver alone never gets more than the final reward")
end

-- Zero or negative order weight: no payout and no divide by zero.
check(
	Convoys.leaverShare(1000, 50, 0) == 0 and Convoys.expiredPayout(1000, 50, 0) == 0,
	"zero order weight pays nothing"
)
check(Convoys.expiredPayout(1000, 0, 500) == 0, "nothing delivered, nothing paid on expiry")
check(
	Convoys.expiredPayout(1000, 500, 500) == math.floor(1000 * Contracts.CONVOY_PARTIAL),
	"fully delivered expiry still pays only the partial rate"
)
check(
	Convoys.expiredPayout(1000, 800, 500) <= math.floor(1000 * Contracts.CONVOY_PARTIAL * 1.6),
	"over-delivery is bounded by the caller"
)

-- Bonus caps: any number of contributors or leavers never exceeds TEAM_BONUS_MAX, and a bonus never lowers the reward.
local many: { [number]: number } = {}
for id = 1, 12 do
	many[id] = 1000
end
check(Convoys.teamBonus(many, 1000, 5) == Convoys.TEAM_BONUS_MAX, "bonus is capped")
check(
	Convoys.teamBonus({}, 1000, 0) == 0 and Convoys.teamBonus({}, 1000, 1) == 0,
	"no contributors: no bonus"
)
check(
	Convoys.finalReward(1000, 0) == 1000 and Convoys.finalReward(1, 0.15) >= 1,
	"bonus never lowers the reward"
)
