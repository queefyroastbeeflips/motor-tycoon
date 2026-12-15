-- PartsService (claude): buy and fit rules. Garage distance, tier, money, ownership, one fitted part per slot.
local datas: { [any]: any } = {}
local money = 5000
local sunk: { number } = {}
local refreshed = 0
local dist = 10
local function pos()
	return setmetatable({}, {
		__sub = function()
			return { Magnitude = dist }
		end,
	})
end
local function part(): any
	return {
		Position = pos(),
		IsA = function()
			return true
		end,
	}
end
local garage = part()
local root = part()
local workspace = {
	FindFirstChild = function()
		return garage
	end,
}
local player: any = { Character = {
	FindFirstChild = function()
		return root
	end,
} }
local load = newServer({
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		sink = function(_, kind, amount)
			if kind ~= "parts" or amount > money then
				return false
			end
			money -= amount
			table.insert(sunk, amount)
			return true
		end,
	},
	NotifyService = { send = function() end },
	RecipeService = {
		rows = function()
			return {}
		end,
	},
	RateLimit = {
		allow = function()
			return true
		end,
	},
	VehicleService = {
		refreshParts = function()
			refreshed += 1
		end,
	},
	Remotes = {
		get = function()
			return { FireClient = function() end, OnServerEvent = { Connect = function() end } }
		end,
	},
}, { Workspace = workspace })
local S = load("PartsService")
local Parts = load("Parts")

datas[player] = { unlocks = {} }
local ok, msg = S.buy(player, "NoSuchPart")
check(ok == false and msg == "Unknown part.", "unknown id refused")
for _, junk in { 5, {}, true } do
	check(
		select(1, S.buy(player, junk)) == false and select(1, S.fit(player, junk)) == false,
		"junk id refused"
	)
end
check(select(1, S.buy({}, "AllTerrainTires")) == false, "no data refused")
check(select(1, S.buy(player, "StreetTires")) == false, "free stock part cannot be bought")

dist = 500
ok, msg = S.buy(player, "AllTerrainTires")
check(
	ok == false and string.find(msg, "Garage") ~= nil and #sunk == 0,
	"too far from the garage: nothing charged"
)
dist = 10

ok, msg = S.buy(player, "MudTires")
check(
	ok == false and #sunk == 0 and datas[player].unlocks[Parts.ownedKey("MudTires")] == nil,
	"tier gate refuses without charging"
)

money = 100
ok = S.buy(player, "AllTerrainTires")
check(
	ok == false and datas[player].unlocks[Parts.ownedKey("AllTerrainTires")] == nil,
	"not enough money: not owned"
)
money = 5000
ok = S.buy(player, "AllTerrainTires")
check(
	ok == true
		and money == 5000 - 600
		and datas[player].unlocks[Parts.ownedKey("AllTerrainTires")] == true,
	"buy charges 600 and records ownership"
)
ok, msg = S.buy(player, "AllTerrainTires")
check(ok == false and money == 4400, "second buy refused, no second charge")

ok = S.fit(player, "MudTires")
check(ok == false, "cannot fit an unowned part")
dist = 500
check(
	select(1, S.fit(player, "AllTerrainTires")) == false and refreshed == 0,
	"cannot fit away from the garage"
)
dist = 10
ok = S.fit(player, "AllTerrainTires")
check(ok == true and refreshed == 1, "fit refreshes the truck")
check(datas[player].unlocks[Parts.fitKey("tires", "AllTerrainTires")] == true, "fitted key saved")
ok = S.fit(player, "StreetTires")
check(
	ok == true and datas[player].unlocks[Parts.fitKey("tires", "AllTerrainTires")] == nil,
	"refitting stock clears the slot, only one per slot"
)
local st = S.state(player)
check(st ~= nil and st.owned.AllTerrainTires == true, "state reports ownership")
