--!strict
-- Convoy v2 rules (flag convoyV2, docs/DESIGN/CONVOYS_V2.md). Pure functions with no Roblox objects, so tests run them
-- directly. ConvoyService calls these; the numbers live here and the base reward numbers stay in Config/Contracts.

local Contracts = require(script.Parent.Contracts)
local Materials = require(script.Parent.Materials)

local Convoys = {}

Convoys.MAX_LINES = 3 -- materials in one order
Convoys.SIZE_GROWTH = 0.25 -- the order weighs 25% more for every extra player in the server
Convoys.SIZE_MAX = 2.0 -- and never more than double
Convoys.TEAM_BONUS_PER = 0.05 -- reward bonus per extra real contributor, paid by the game (the friends bonus pattern)
Convoys.TEAM_BONUS_MAX = 0.15
Convoys.MIN_SHARE_FOR_BONUS = 0.05 -- a contributor counts for the bonus only after delivering 5% of the order's weight

export type Line = { material: string, qty: number, delivered: number }
export type Row = {
	userId: number,
	name: string,
	weight: number,
	percent: number,
	amount: number,
	leftEarly: boolean,
}

-- How many materials the order asks for: 1, plus 1 from tier 1 up, plus 1 when three or more players are here.
function Convoys.lineCount(averageTier: number, players: number): number
	local n = 1
	if averageTier >= 1 then
		n += 1
	end
	if players >= 3 then
		n += 1
	end
	return math.min(n, Convoys.MAX_LINES)
end

function Convoys.sizeScale(players: number): number
	return math.min(Convoys.SIZE_MAX, 1 + Convoys.SIZE_GROWTH * (math.max(1, players) - 1))
end

-- Builds the order lines and the base reward. rand(lo, hi) returns a whole number in lo..hi (math.random in the game).
-- With one line and one player this gives exactly the v1 order: floor(weight / unit weight) units, ceil(value * mult).
function Convoys.build(
	averageTier: number,
	players: number,
	rand: (number, number) -> number
): ({ Line }, number)
	local pool = table.clone(Contracts.CONVOY_POOL)
	local count = math.min(Convoys.lineCount(averageTier, players), #pool)
	local minWeight, maxWeight = Contracts.convoyWeightRange(averageTier)
	local perLine = rand(minWeight, maxWeight) * Convoys.sizeScale(players) / count
	local lines: { Line } = {}
	local value = 0
	for _ = 1, count do
		local material = table.remove(pool, rand(1, #pool)) :: string
		local def = Materials[material]
		local qty = math.max(1, math.floor(perLine / def.weight))
		table.insert(lines, { material = material, qty = qty, delivered = 0 })
		value += qty * def.rawValue
	end
	return lines, math.ceil(value * Contracts.CONVOY_MULT)
end

function Convoys.orderWeight(lines: { Line }): number
	local sum = 0
	for _, line in lines do
		sum += line.qty * Materials[line.material].weight
	end
	return sum
end

function Convoys.deliveredWeight(lines: { Line }): number
	local sum = 0
	for _, line in lines do
		sum += line.delivered * Materials[line.material].weight
	end
	return sum
end

-- Reward bonus for working together: contributors who delivered at least MIN_SHARE_FOR_BONUS of the order's weight,
-- counting players who already left (leftEarly of them), 5% each beyond the first, up to 15%.
function Convoys.teamBonus(
	weights: { [number]: number },
	orderWeight: number,
	leftEarly: number?
): number
	local need = orderWeight * Convoys.MIN_SHARE_FOR_BONUS
	local n = leftEarly or 0
	for _, w in weights do
		if w >= need then
			n += 1
		end
	end
	if n < 2 then
		return 0
	end
	return math.min(Convoys.TEAM_BONUS_MAX, Convoys.TEAM_BONUS_PER * (n - 1))
end

-- The money a finished order pays: the base reward plus the team bonus.
function Convoys.finalReward(base: number, bonus: number): number
	return math.ceil(base * (1 + bonus))
end

-- What an expired order pays in total (v1 rule): the delivered fraction of the reward at CONVOY_PARTIAL.
function Convoys.expiredPayout(base: number, delivered: number, orderWeight: number): number
	if orderWeight <= 0 then
		return 0
	end
	return math.floor(base * (delivered / orderWeight) * Contracts.CONVOY_PARTIAL)
end

-- What a player who leaves mid-job is owed at once (paid on their next join): their weight's share at the partial rate,
-- never counting the team bonus (it is only earned when the order is delivered).
function Convoys.leaverShare(base: number, weight: number, orderWeight: number): number
	if orderWeight <= 0 then
		return 0
	end
	return math.floor(base * (weight / orderWeight) * Contracts.CONVOY_PARTIAL)
end

-- Receipt rows, biggest contributor first. `departed` is the weight of players already settled when they left; they
-- appear as one "Left early" row and are never paid again (leftEarly = true, amount 0).
function Convoys.rows(
	weights: { [number]: number },
	names: { [number]: string },
	departed: number,
	total: number
): { Row }
	local all = table.clone(weights)
	if departed > 0 then
		all[0] = departed -- nobody has userId 0
	end
	local shares = Contracts.convoySplit(all, total)
	local sum = 0
	for _, w in all do
		sum += w
	end
	local rows: { Row } = {}
	for id, w in all do
		table.insert(rows, {
			userId = id,
			name = if id == 0 then "Left early" else names[id] or "Player",
			weight = w,
			percent = if sum > 0 then math.floor(100 * w / sum + 0.5) else 0,
			amount = if id == 0 then 0 else shares[id] or 0,
			leftEarly = id == 0,
		})
	end
	table.sort(rows, function(a, b)
		if a.leftEarly ~= b.leftEarly then
			return b.leftEarly -- the "Left early" row goes last
		end
		if a.weight ~= b.weight then
			return a.weight > b.weight
		end
		return a.userId < b.userId
	end)
	return rows
end

return Convoys
