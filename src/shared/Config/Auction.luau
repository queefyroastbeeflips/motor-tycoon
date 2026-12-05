--!strict
-- Auction house rules (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md section 4). Pure data and math. All TEST VALUES.

local Auction = {}

Auction.FEE = 0.1 -- burned: nobody receives it
Auction.MAX_LISTINGS = 8
Auction.HISTORY = 10 -- sales remembered on each item

Auction.PAINT_BOUNDS = {
	paint_sandstorm = { 20, 5000 },
	paint_olive = { 20, 5000 },
	paint_candy = { 50, 20000 },
	paint_chrome = { 200, 100000 },
} :: { [string]: { number } }

-- A part may be listed from half to fifty times what the dealer would pay for it.
function Auction.partBounds(value: number): (number, number)
	return math.max(1, math.floor(value / 2)), math.max(1, math.floor(value * 50))
end

function Auction.validPrice(price: unknown, low: number, high: number): boolean
	if typeof(price) ~= "number" then
		return false
	end
	local n = price :: number
	-- NaN fails every comparison, so it is refused here too.
	return n >= low and n <= high and n % 1 == 0
end

-- What the seller gets and what is burned.
function Auction.split(price: number): (number, number)
	local fee = math.max(1, math.floor(price * Auction.FEE))
	return math.max(0, price - fee), fee
end

return Auction
