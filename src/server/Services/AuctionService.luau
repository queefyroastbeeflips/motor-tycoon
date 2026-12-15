--!strict
-- AuctionService: the auction house on ONE server (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md section 4). Flag auction.
-- A listed thing leaves the seller's stash or collection and sits in data.listings (escrow) in the seller's own save.
-- Listings show to everyone in the seller's server while the seller is there.
-- A sale, in this order, so that a crash can lose a trade in progress but never make two of anything:
--   1. take the listing from the seller and SAVE the seller; if that save fails, nothing happened
--   2. take the buyer's coins and give the thing; save the buyer
--   3. add the proceeds (less the burned fee) to the seller's data.auctionDue, collected with a button
-- A player who leaves in the middle is held back from the release save until the sale is finished.
-- Studio: ServerStorage.DevAuction:Fire(player, "ghost" price | "info")

local HttpService = game:GetService("HttpService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Auction = require(ReplicatedStorage.Shared.Config.Auction)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Rolls = require(ReplicatedStorage.Shared.Config.Rolls)
local Paint = require(ReplicatedStorage.Shared.Config.Paint)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local Items = require(script.Parent.Items)
local TradeLocks = require(script.Parent.TradeLocks)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local PartStash = require(script.Parent.PartStash)
local VehicleService = require(script.Parent.VehicleService)

local AuctionService = {}

-- A seller whose listings can be bought. Ghosts are Studio test sellers with no player and no save.
type Seller = { id: number, name: string, data: any, player: Player? }

local busy: { [any]: boolean } = {} -- players (and ghosts) with a sale in progress
local ghosts: { Seller } = {}
local tradeAllowed: { [Player]: boolean } = {} -- only a successful answer is remembered

local function newId(): string
	return HttpService:GenerateGUID(false)
end

-- May this player trade things that came from a paid roll? Yields on first use.
function AuctionService.paidTradeAllowed(player: Player): boolean
	if tradeAllowed[player] ~= nil then
		return tradeAllowed[player]
	end
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok or typeof(info) ~= "table" then
		return false
	end
	tradeAllowed[player] = (info :: any).IsPaidItemTradingAllowed == true
	return tradeAllowed[player]
end

-- Did it come from a roll (and so possibly from money)?
function AuctionService.isPaid(kind: string, entry: any): boolean
	if kind == "part" then
		return entry.i ~= nil -- only RollService sets a part's i
	end
	return string.sub(entry.from or "", 1, 5) == "roll:"
end

function AuctionService.name(kind: string, entry: any): string
	if kind == "part" then
		local def = PartCatalog.byId[entry.d]
		return string.format(
			"%s %s (%s)",
			PartCatalog.RARITY_NAMES[entry.r] or "?",
			if def then def.name else entry.d,
			PartCatalog.CONDITION_NAMES[entry.c] or "?"
		)
	end
	local prizes: { Rolls.Prize } = Rolls.CRATES.Paint.items or {}
	for _, prize in ipairs(prizes) do
		if prize.id == entry.d then
			return prize.name .. " paint"
		end
	end
	return entry.d
end

-- Lowest and highest price, or nil if this thing cannot be traded.
function AuctionService.bounds(kind: string, entry: any): (number?, number?)
	if kind == "part" then
		if not PartCatalog.byId[entry.d] then
			return nil, nil
		end
		local low, high = Auction.partBounds(entry.v)
		return low, high
	end
	local pair = Auction.PAINT_BOUNDS[entry.d]
	if not pair then
		return nil, nil
	end
	return pair[1], pair[2]
end

local function idOf(kind: string, entry: any): string
	if kind == "part" then
		-- Stripped parts get their id the first time they are shown for sale. `i` stays reserved for rolled parts.
		entry.u = entry.u or entry.i or newId()
		return entry.u
	end
	return entry.i
end

local function listingAt(data: any, id: string): (any?, number?)
	for index, listing in data.listings do
		if listing.i == id then
			return listing, index
		end
	end
	return nil, nil
end

-- A paint whose last copy has gone comes off the truck.
local function repaintIfGone(player: Player, data: any, defId: string)
	if Items.has(data, defId) then
		return
	end
	local index = Paint.activeIndex(data.unlocks)
	if index and Paint.COLORS[index].requiresItem == defId then
		VehicleService.clearPaint(player)
	end
end

local function giveBack(data: any, kind: string, entry: any)
	if kind == "part" then
		PartStash.add(data, entry, os.time())
	else
		table.insert(data.items, entry) -- over the cap if need be: nothing is ever deleted
	end
end

-- Puts one thing from the stash or collection up for sale. Returns ok, message.
function AuctionService.list(
	player: Player,
	kind: unknown,
	id: unknown,
	price: unknown
): (boolean, string)
	if not Flags.enabled("auction") then
		return false, "The auction house is closed."
	end
	if (kind ~= "part" and kind ~= "item") or typeof(id) ~= "string" then
		return false, "Invalid request."
	end
	local k = kind :: string
	-- Ask the policy first: nothing below this block yields.
	local mayTradePaid = AuctionService.paidTradeAllowed(player)
	local data: any = DataService.get(player)
	if not data then
		return false, "Your data is still loading."
	end
	if #data.listings >= Auction.MAX_LISTINGS then
		return false, string.format("You can have %d listings at once.", Auction.MAX_LISTINGS)
	end
	local source = if k == "part" then data.stash else data.items
	for index, entry in source do
		if (k == "part" and (entry.u or entry.i) ~= id) or (k == "item" and entry.i ~= id) then
			continue
		end
		if TradeLocks.has(player.UserId, k, id :: string) then
			return false, "That is in a trade right now."
		end
		local low, high = AuctionService.bounds(k, entry)
		if not low or not high then
			return false, "That cannot be traded."
		end
		if AuctionService.isPaid(k, entry) and not mayTradePaid then
			return false, "Your account cannot trade items that came from a roll."
		end
		if not Auction.validPrice(price, low, high) then
			return false, string.format("Price must be a whole number from %d to %d.", low, high)
		end
		table.remove(source, index)
		table.insert(data.listings, {
			i = newId(),
			kind = k,
			e = entry,
			price = price,
			at = os.time(),
		})
		DataService.markDirty(player)
		if k == "item" then
			repaintIfGone(player, data, entry.d)
		end
		return true, "Listed " .. AuctionService.name(k, entry) .. "."
	end
	return false, "You no longer have that."
end

function AuctionService.cancel(player: Player, listingId: unknown): (boolean, string)
	local data: any = DataService.get(player)
	if not data or typeof(listingId) ~= "string" then
		return false, "Invalid request."
	end
	-- Allowed while the flag is off: players must always be able to get their things back.
	local listing, index = listingAt(data, listingId)
	if not listing or not index then
		return false, "That listing is gone."
	end
	-- A full Stash would send the part to lost and found, which expires. It stays safely listed instead.
	if listing.kind == "part" and #data.stash >= PartStash.CAP then
		return false, "Your Parts Stash is full. Make room first."
	end
	table.remove(data.listings, index)
	giveBack(data, listing.kind, listing.e)
	DataService.markDirty(player)
	return true, "Took back " .. AuctionService.name(listing.kind, listing.e) .. "."
end

function AuctionService.collect(player: Player): (boolean, string)
	local data: any = DataService.get(player)
	if not data or data.auctionDue <= 0 then
		return false, "Nothing to collect."
	end
	local amount = data.auctionDue
	data.auctionDue = 0
	if not Ledger.source(player, "auction", amount) then
		data.auctionDue = amount
		return false, "Could not collect. Try again."
	end
	DataService.markDirty(player)
	return true, string.format("Collected $%d.", amount)
end

-- Everyone whose listings are on sale here.
function AuctionService.sellers(): { Seller }
	local list: { Seller } = {}
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data then
			table.insert(
				list,
				{ id = player.UserId, name = player.DisplayName, data = data, player = player }
			)
		end
	end
	for _, ghost in ghosts do
		table.insert(list, ghost)
	end
	return list
end

local function save(seller: Seller): boolean
	local player = seller.player
	if not player then
		return true
	end
	return DataService.saveNow(player)
end

local function trade(buyer: Player, seller: Seller, listingId: string): (boolean, string)
	local sellerData = seller.data
	local buyerData: any = DataService.get(buyer)
	local listing, index = listingAt(sellerData, listingId)
	if not buyerData or not listing or not index then
		return false, "Sold or taken back."
	end
	local price = listing.price
	if buyerData.money < price then
		return false, "Not enough money."
	end
	if listing.kind == "part" then
		if #buyerData.stash >= PartStash.CAP then
			return false, "Your Parts Stash is full."
		end
	elseif #buyerData.items >= Items.CAP then
		return false, "Your collection is full."
	end
	-- 1. Out of the seller's save first.
	table.remove(sellerData.listings, index)
	if not save(seller) then
		table.insert(sellerData.listings, listing)
		return false, "The trade could not be saved. Nothing changed."
	end
	-- 2. The save yielded: the buyer's money is checked again by the sink itself.
	if not Ledger.sink(buyer, "auction", price) then
		table.insert(sellerData.listings, listing)
		save(seller)
		return false, "Not enough money."
	end
	local entry = listing.e
	entry.h = entry.h or {}
	table.insert(entry.h, { from = seller.id, to = buyer.UserId, price = price, at = os.time() })
	while #entry.h > Auction.HISTORY do
		table.remove(entry.h, 1)
	end
	giveBack(buyerData, listing.kind, entry)
	DataService.markDirty(buyer)
	DataService.saveNow(buyer) -- a failure here is retried by the autosave
	-- 3. Pay the seller.
	local proceeds = Auction.split(price)
	sellerData.auctionDue += proceeds
	local sellerPlayer = seller.player
	if sellerPlayer then
		DataService.markDirty(sellerPlayer)
		save(seller)
		NotifyService.send(
			sellerPlayer,
			string.format("Sold! $%d is waiting at the auction house.", proceeds)
		)
	end
	return true, "Bought " .. AuctionService.name(listing.kind, entry) .. "."
end

function AuctionService.buy(buyer: Player, sellerId: unknown, listingId: unknown): (boolean, string)
	if not Flags.enabled("auction") then
		return false, "The auction house is closed."
	end
	if typeof(sellerId) ~= "number" or typeof(listingId) ~= "string" then
		return false, "Invalid request."
	end
	local mayTradePaid = AuctionService.paidTradeAllowed(buyer)
	local seller: Seller? = nil
	for _, candidate in AuctionService.sellers() do
		if candidate.id == sellerId then
			seller = candidate
		end
	end
	if not seller or seller.player == buyer then
		return false, "Sold or taken back."
	end
	local found = seller :: Seller
	local listing = listingAt(found.data, listingId)
	if not listing then
		return false, "Sold or taken back."
	end
	if AuctionService.isPaid(listing.kind, listing.e) and not mayTradePaid then
		return false, "Your account cannot trade items that came from a roll."
	end
	local other: any = found.player or found
	if busy[buyer] or busy[other] then
		return false, "A trade is already going. Try again."
	end
	busy[buyer], busy[other] = true, true
	local ran, ok, message = pcall(trade, buyer, found, listingId)
	busy[buyer], busy[other] = nil, nil
	if not ran then
		warn("[Auction] trade failed: " .. tostring(ok))
		return false, "The trade failed."
	end
	return ok == true, tostring(message)
end

local function row(kind: string, entry: any, id: string): any
	local low, high = AuctionService.bounds(kind, entry)
	return {
		id = id,
		kind = kind,
		name = AuctionService.name(kind, entry),
		low = low,
		high = high,
		value = if kind == "part" then entry.v else low,
	}
end

-- What the screen shows. Yields the first time (PolicyService).
function AuctionService.state(player: Player, message: string?, open: boolean?): any?
	local mayTradePaid = AuctionService.paidTradeAllowed(player)
	local data: any = DataService.get(player)
	if not data then
		return nil
	end
	local buy, sell, mine = {}, {}, {}
	for _, seller in AuctionService.sellers() do
		if seller.player == player then
			continue
		end
		for _, listing in seller.data.listings do
			if AuctionService.isPaid(listing.kind, listing.e) and not mayTradePaid then
				continue
			end
			local made = row(listing.kind, listing.e, listing.i)
			made.price, made.seller, made.sellerId = listing.price, seller.name, seller.id
			table.insert(buy, made)
		end
	end
	for _, kind in { "item", "part" } do
		local source: any = if kind == "item" then data.items else data.stash
		for _, entry in source do
			if AuctionService.isPaid(kind, entry) and not mayTradePaid then
				continue
			end
			if AuctionService.bounds(kind, entry) then
				table.insert(sell, row(kind, entry, idOf(kind, entry)))
			end
		end
	end
	for _, listing in data.listings do
		local made = row(listing.kind, listing.e, listing.i)
		made.price = listing.price
		table.insert(mine, made)
	end
	return {
		buy = buy,
		sell = sell,
		mine = mine,
		due = data.auctionDue,
		fee = Auction.FEE,
		message = message,
		open = open,
	}
end

-- One request from the screen: "open" | "list" kind id price | "cancel" id | "buy" sellerId id | "collect".
function AuctionService.action(
	player: Player,
	action: unknown,
	a: unknown,
	b: unknown,
	c: unknown
): any?
	if action == "open" then
		if not Flags.enabled("auction") then
			if Flags.killed("auction") then
				require(script.Parent.NotifyService).send(
					player,
					"The auction house is switched off for now"
				) -- C80
			end
			return nil
		end
		return AuctionService.state(player, nil, true)
	end
	local message: string
	if action == "list" then
		local _, text = AuctionService.list(player, a, b, c)
		message = text
	elseif action == "cancel" then
		local _, text = AuctionService.cancel(player, a)
		message = text
	elseif action == "buy" then
		local _, text = AuctionService.buy(player, a, b)
		message = text
	elseif action == "collect" then
		local _, text = AuctionService.collect(player)
		message = text
	else
		return nil
	end
	return AuctionService.state(player, message, nil)
end

local function devHook()
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevAuction"
	hook.Parent = ServerStorage
	hook.Event:Connect(function(player: Player, action: unknown, value: unknown)
		local data: any = DataService.get(player)
		if action == "ghost" and typeof(value) == "number" then
			-- A pretend seller with one rare engine, so buying can be tried with one player.
			table.insert(ghosts, {
				id = -(#ghosts + 1),
				name = "Test seller",
				player = nil,
				data = {
					auctionDue = 0,
					listings = {
						{
							i = newId(),
							kind = "part",
							e = { d = Rolls.parts()[1], r = 3, c = 3, v = 40 },
							price = value,
							at = os.time(),
						},
					},
				},
			})
		end
		if data then
			local ghostDue = 0
			for _, ghost in ghosts do
				ghostDue += ghost.data.auctionDue
			end
			print(
				string.format(
					"[Auction] money %d stash %d items %d listings %d due %d ghostDue %d",
					data.money,
					#data.stash,
					#data.items,
					#data.listings,
					data.auctionDue,
					ghostDue
				)
			)
		end
	end)
end

function AuctionService.start()
	Remotes.get("AuctionAction").OnServerEvent
		:Connect(function(player: Player, action: unknown, a: unknown, b: unknown, c: unknown)
			if not RateLimit.allow(player, "AuctionAction") then
				return
			end
			local state = AuctionService.action(player, action, a, b, c)
			if state and player.Parent then
				Remotes.get("AuctionState"):FireClient(player, state)
			end
		end)
	-- A leaving player is not saved and released in the middle of a sale.
	DataService.onBeforeRelease(function(player: Player)
		while busy[player] do
			task.wait(0.1)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		tradeAllowed[player] = nil
	end)
	task.spawn(function()
		while true do
			ReplicatedStorage:SetAttribute(
				"AuctionActive",
				if Flags.enabled("auction") then true else nil
			)
			task.wait(1)
		end
	end)
	if RunService:IsStudio() then
		devHook()
	end
end

return AuctionService
