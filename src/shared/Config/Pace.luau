--!strict
-- Coins per minute per way of earning (BUILD_QUEUE_V2 V2-16). Pure math; the Ledger feeds it.
-- Each payment is charged with the time since the previous loop payment (or since joining), so the minutes of all
-- loops add up to the time played, minus idle gaps. One-off bonuses (codex, daily, objectives) take no time.
-- Limits: stock saved from earlier play makes the first sale look rich; a long haul counts in full only up to IDLE_CAP.

local Pace = {}

Pace.IDLE_CAP = 600 -- seconds; a longer gap counts as this much (the player was away or exploring)
Pace.MIN_PAYMENTS = 3 -- a loop is only compared once it has this many payments
Pace.MIN_SECONDS = 180 -- and this much time
Pace.TARGET_SPREAD = 2 -- docs/MONEY_AND_FUN fun rule 1

-- Ledger kind -> loop. Kinds that are not here are bonuses.
Pace.LOOPS = {
	sell = "materials",
	partsale = "parts",
	restore = "restore",
	contract = "contracts",
	event = "events",
	rush = "events",
	recovery = "recovery",
} :: { [string]: string }

export type Loop = { coins: number, seconds: number, payments: number }
export type State = {
	joined: number,
	last: number,
	loops: { [string]: Loop },
	bonus: number,
	firstPay: number?, -- seconds after joining
	firstBuy: number?,
}
export type Row = {
	loop: string,
	coins: number,
	minutes: number,
	payments: number,
	perMinute: number,
	enough: boolean,
}

function Pace.new(now: number): State
	return { joined = now, last = now, loops = {}, bonus = 0, firstPay = nil, firstBuy = nil }
end

function Pace.earn(state: State, kind: string, amount: number, now: number)
	local name = Pace.LOOPS[kind]
	if not name then
		state.bonus += amount
		return
	end
	local loop = state.loops[name]
	if not loop then
		loop = { coins = 0, seconds = 0, payments = 0 }
		state.loops[name] = loop
	end
	loop.coins += amount
	loop.seconds += math.clamp(now - state.last, 0, Pace.IDLE_CAP)
	loop.payments += 1
	state.last = now
	state.firstPay = state.firstPay or now - state.joined
end

function Pace.spend(state: State, now: number)
	state.firstBuy = state.firstBuy or now - state.joined
end

-- One row per loop, best paying first.
function Pace.rows(state: State): { Row }
	local rows: { Row } = {}
	for name, loop in state.loops do
		-- A burst of payments in the same second must not read as an enormous rate.
		local minutes = math.max(loop.seconds, 1) / 60
		table.insert(rows, {
			loop = name,
			coins = loop.coins,
			minutes = loop.seconds / 60,
			payments = loop.payments,
			perMinute = loop.coins / minutes,
			enough = loop.payments >= Pace.MIN_PAYMENTS and loop.seconds >= Pace.MIN_SECONDS,
		})
	end
	table.sort(rows, function(a, b)
		return a.perMinute > b.perMinute
	end)
	return rows
end

-- Best over worst rate among loops with enough data; nil until there are two such loops.
function Pace.spread(rows: { Row }): number?
	local high, low, count = 0, math.huge, 0
	for _, row in rows do
		if row.enough then
			high = math.max(high, row.perMinute)
			low = math.min(low, row.perMinute)
			count += 1
		end
	end
	if count < 2 or low <= 0 then
		return nil
	end
	return high / low
end

return Pace
