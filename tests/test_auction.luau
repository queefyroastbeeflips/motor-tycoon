-- Auction house: escrow, prices, the fee, and above all that nothing is ever doubled when a save or payment fails.
local flag = true
local datas, saveOk, duringSave, tradePaid = {}, true, nil, true
local ids = 0
local load
load = newServer({
	Flags = {
		enabled = function()
			return flag
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
		saveNow = function(p)
			if duringSave then
				duringSave(p)
			end
			return saveOk
		end,
	},
	Ledger = {
		sink = function(p, _, n)
			if datas[p].money < n then
				return false
			end
			datas[p].money -= n
			return true
		end,
		source = function(p, _, n)
			datas[p].money += n
			return true
		end,
	},
	NotifyService = { send = function() end },
	VehicleService = {
		clearPaint = function(p)
			datas[p].repainted = true
		end,
	},
	RateLimit = {
		allow = function()
			return true
		end,
	},
	Remotes = {},
}, {
	HttpService = {
		GenerateGUID = function()
			ids += 1
			return "id" .. ids
		end,
	},
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			return { IsPaidItemTradingAllowed = tradePaid }
		end,
	},
	Players = {
		GetPlayers = function()
			local list = {}
			for p in datas do
				table.insert(list, p)
			end
			return list
		end,
	},
})
local Auction, Service, Rolls, Paint =
	load("Auction"), load("AuctionService"), load("Rolls"), load("Paint")

local partId = Rolls.parts()[1]
local nextUser = 0
local function newPlayer(money)
	nextUser += 1
	local p = { UserId = nextUser, DisplayName = "P" .. nextUser }
	datas[p] = {
		money = money,
		stash = {},
		lostFound = {},
		items = {},
		listings = {},
		auctionDue = 0,
		unlocks = {},
	}
	return p
end
local function reset()
	datas, saveOk, duringSave = {}, true, nil
end
-- Copies of the part anywhere in either save.
local function copies(entry)
	local n = 0
	for _, d in datas do
		for _, e in d.stash do
			n += if e == entry then 1 else 0
		end
		for _, l in d.listings do
			n += if l.e == entry then 1 else 0
		end
	end
	return n
end
local function listed(price)
	local seller, buyer = newPlayer(0), newPlayer(1000)
	local entry = { d = partId, r = 2, c = 3, v = 100 }
	entry.u = "part"
	table.insert(datas[seller].stash, entry)
	local ok = Service.list(seller, "part", "part", price or 200)
	check(ok, "listed")
	return seller, buyer, entry, datas[seller].listings[1].i
end

check(Auction.split(200) == 180, "ten percent burned")
check(Auction.split(1) == 0, "the fee is at least one")
check(not Auction.validPrice(0 / 0, 1, 10) and not Auction.validPrice(1.5, 1, 10), "whole numbers")
check(not Auction.validPrice("5", 1, 10) and not Auction.validPrice(math.huge, 1, 10), "bad prices")

local seller, buyer, entry, id = listed()
check(#datas[seller].stash == 0 and copies(entry) == 1, "listing moves it into escrow")
check(not Service.list(seller, "part", "part", 200), "cannot list it twice")
check(not Service.buy(seller, seller.UserId, id), "cannot buy your own")
local ok = Service.buy(buyer, seller.UserId, id)
check(ok and datas[buyer].money == 800, "buyer pays")
check(datas[buyer].stash[1] == entry and copies(entry) == 1, "buyer has the only copy")
check(datas[seller].auctionDue == 180 and datas[seller].money == 0, "proceeds wait")
check(entry.h[1].from == seller.UserId and entry.h[1].to == buyer.UserId, "history")
check(not Service.buy(buyer, seller.UserId, id), "sold once")
check(
	Service.collect(seller) and datas[seller].money == 180 and datas[seller].auctionDue == 0,
	"collected"
)
check(not Service.collect(seller), "only once")

reset()
seller, buyer, entry, id = listed()
saveOk = false
check(not Service.buy(buyer, seller.UserId, id), "failed seller save stops the sale")
check(
	datas[buyer].money == 1000 and #datas[seller].listings == 1 and copies(entry) == 1,
	"nothing changed"
)

reset()
seller, buyer, entry, id = listed()
duringSave = function()
	datas[buyer].money = 0 -- spent elsewhere while the save was running
end
check(not Service.buy(buyer, seller.UserId, id), "money is checked again")
check(
	#datas[seller].listings == 1 and copies(entry) == 1 and datas[seller].auctionDue == 0,
	"listing restored"
)

reset()
seller, buyer, entry, id = listed()
local rival = newPlayer(1000)
local second
duringSave = function()
	duringSave = nil
	second = Service.buy(rival, seller.UserId, id)
end
check(Service.buy(buyer, seller.UserId, id), "first buyer wins")
check(
	second == false and datas[rival].money == 1000 and copies(entry) == 1,
	"second buyer gets nothing"
)

reset()
seller, buyer, entry, id = listed()
check(
	Service.cancel(seller, id) and datas[seller].stash[1] == entry and copies(entry) == 1,
	"taken back"
)
check(not Service.cancel(seller, id), "only once")
check(not Service.list(seller, "part", "part", 49), "below the floor")
check(not Service.list(seller, "part", "part", 5001), "above the ceiling")
flag = false
check(not Service.list(seller, "part", "part", 200), "closed")
flag = true
for i = 1, Auction.MAX_LISTINGS do
	datas[seller].listings[i] =
		{ i = "x" .. i, kind = "part", e = { d = partId, r = 1, c = 1, v = 10 }, price = 10 }
end
check(not Service.list(seller, "part", "part", 200), "listing limit")

reset()
seller, buyer, entry, id = listed()
for i = 1, 60 do
	datas[seller].stash[i] = { d = partId, r = 1, c = 1, v = 10 }
end
check(not Service.cancel(seller, id), "a full Stash keeps the part listed")
check(
	#datas[seller].listings == 1 and #datas[seller].lostFound == 0 and copies(entry) == 1,
	"still safe"
)

-- Paint: the truck loses a colour whose last copy is listed; rolled things need the trading policy.
reset()
seller, buyer = newPlayer(0), newPlayer(100000)
local olive
for index, colour in Paint.COLORS do
	if colour.requiresItem == "paint_olive" then
		olive = index
	end
end
datas[seller].unlocks[Paint.key(olive)] = true
datas[seller].items = {
	{ i = "a", d = "paint_olive", at = 0, from = "roll:Paint" },
	{ i = "b", d = "paint_olive", at = 0, from = "roll:Paint" },
}
check(
	Service.list(seller, "item", "a", 100) and not datas[seller].repainted,
	"a spare keeps the paint"
)
check(Service.list(seller, "item", "b", 100) and datas[seller].repainted, "last copy repaints")

tradePaid = false
local blocked = newPlayer(100000)
check(not Service.buy(blocked, seller.UserId, datas[seller].listings[1].i), "policy blocks buying")
check(#Service.state(blocked).buy == 0, "and hides the listing")
check(datas[blocked].money == 100000, "nothing charged")
