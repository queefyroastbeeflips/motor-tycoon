--!strict
-- TradeLocks (docs/TRADING_SPEC.md "Anti-exploit rules"): what each player has put in a trade right now. While a thing
-- is listed here it cannot be sold, auctioned, applied or driven by its owner. The list lives only in server memory:
-- nothing is saved, so a crash or a leave frees everything and the owner's save never changed. No requires, so any
-- service may use it without a require cycle.

local TradeLocks = {}

local held: { [number]: { [string]: boolean } } = {}

function TradeLocks.key(kind: string, id: string): string
	return kind .. ":" .. id
end

-- Replaces this player's locked things with `keys` (made with TradeLocks.key).
function TradeLocks.set(userId: number, keys: { string })
	local mine: { [string]: boolean } = {}
	for _, key in keys do
		mine[key] = true
	end
	held[userId] = mine
end

function TradeLocks.clear(userId: number)
	held[userId] = nil
end

function TradeLocks.has(userId: number, kind: string, id: string): boolean
	local mine = held[userId]
	return mine ~= nil and mine[TradeLocks.key(kind, id)] == true
end

function TradeLocks.count(userId: number): number
	local n = 0
	local mine = held[userId]
	if mine then
		for _ in mine do
			n += 1
		end
	end
	return n
end

return TradeLocks
