-- DecorService buy/place (claude): yard range, ownership, money, tier, one copy per spot, junk slots.
local datas: { [any]: any } = {}
local money = 100000
local sunk: { number } = {}
local inYard = true
local pos: any = { X = 5, Z = 5 }
local rootPart: any = {
	Position = pos,
	IsA = function()
		return true
	end,
}
local player: any = { Character = {
	FindFirstChild = function()
		return rootPart
	end,
} }
pos = setmetatable({ X = 5, Z = 5 }, {
	__sub = function(a: any)
		return { X = inYard and a.X or 9999, Z = inYard and a.Z or 9999 }
	end,
})
rootPart.Position = pos
local load = newServer({
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		sink = function(_, kind, amount)
			if kind ~= "decor" or amount > money then
				return false
			end
			money -= amount
			table.insert(sunk, amount)
			return true
		end,
	},
	NotifyService = { send = function() end },
	PlotService = {
		get = function()
			return { cells = 2, origin = {} }
		end,
	},
	RateLimit = {
		allow = function()
			return true
		end,
	},
	Remotes = {
		get = function()
			return { FireClient = function() end, OnServerEvent = { Connect = function() end } }
		end,
	},
}, nil)
local S = load("DecorService")
local Decor = load("Decor")
S.refresh = function() end

datas[player] = { unlocks = {} }
local free, paid, gated
for _, d in Decor.LIST do
	if d.unlockTier == 0 and d.price > 0 and not paid then
		paid = d
	end
	if d.unlockTier > 0 and not gated then
		gated = d
	end
end
check(paid ~= nil, "a tier 0 priced decor item exists")
for _, junk in { 5, {}, true, "Nope" } do
	check(select(1, S.buy(player, junk)) == false, "junk buy id refused")
end
check(select(1, S.buy({}, paid.id)) == false, "no data refused")
inYard = false
check(
	select(1, S.buy(player, paid.id)) == false and #sunk == 0,
	"outside yard: refused, not charged"
)
inYard = true
if gated then
	check(
		select(1, S.buy(player, gated.id)) == false and #sunk == 0,
		"tier gate refused, not charged"
	)
end
money = 0
check(
	select(1, S.buy(player, paid.id)) == false
		and datas[player].unlocks[Decor.ownedKey(paid.id)] == nil,
	"no money: not owned"
)
money = 100000
check(
	S.buy(player, paid.id) == true and money == 100000 - paid.price,
	"buy charges exactly the price"
)
check(select(1, S.buy(player, paid.id)) == false and #sunk == 1, "already owned: no second charge")

check(select(1, S.place(player, 1, "Nope")) == false, "unknown item refused")
check(
	select(1, S.place(player, 0, paid.id)) == false
		and select(1, S.place(player, Decor.SLOT_COUNT + 1, paid.id)) == false,
	"slot range checked"
)
check(
	select(1, S.place(player, 1.5, paid.id)) == false
		and select(1, S.place(player, "1", paid.id)) == false,
	"non-integer slot refused"
)
check(select(1, S.place(player, 0 / 0, paid.id)) == false, "NaN slot refused")
inYard = false
check(select(1, S.place(player, 1, paid.id)) == false, "place outside yard refused")
inYard = true
check(select(1, S.place(player, 1, "")) == true, "empty id clears a spot")
check(
	S.place(player, 1, paid.id) == true and datas[player].unlocks[Decor.slotKey(1, paid.id)] == true,
	"owned item placed"
)
check(S.place(player, 2, paid.id) == true, "moved")
check(
	datas[player].unlocks[Decor.slotKey(1, paid.id)] == nil
		and datas[player].unlocks[Decor.slotKey(2, paid.id)] == true,
	"one copy shows in one spot"
)
check(
	S.place(player, 2, nil) == true and datas[player].unlocks[Decor.slotKey(2, paid.id)] == nil,
	"nil clears the spot"
)
if gated then
	check(select(1, S.place(player, 1, gated.id)) == false, "cannot place unowned item")
end
