-- Rolls: shown odds are the rolled odds, restricted players never roll, and Bolts and parts move together.
local on, restricted, broken, asks = true, false, false, 0
local data = nil
local roll = 0
Random = {
	new = function()
		return {
			NextNumber = function()
				return roll
			end,
		}
	end,
}
local guid = 0
local load = newServer({
	RateLimit = {},
	Remotes = {},
	Flags = {
		enabled = function()
			return on
		end,
	},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	NotifyService = { send = function() end },
}, {
	HttpService = {
		GenerateGUID = function()
			guid += 1
			return "id" .. guid
		end,
	},
	PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			asks += 1
			if broken then
				error("policy down")
			end
			return { ArePaidRandomItemsRestricted = restricted }
		end,
	},
})
local Rolls, Service, Bolts, Stash =
	load("Rolls"), load("RollService"), load("Bolts"), load("PartStash")
local crate = Rolls.CRATES.Parts

local function sum(list)
	local total = 0
	for _, v in list do
		total += v
	end
	return total
end
for _, c in Rolls.CRATES do
	check(math.abs(sum(c.odds) - 100) < 1e-9, "odds add to 100")
	for pity = 0, c.pityAt + 1 do
		check(math.abs(sum(Rolls.odds(c, pity)) - 100) < 1e-9, "shown odds add to 100")
	end
end
-- Rolling 10,000 evenly spaced numbers gives exactly the shown percentages.
for _, pity in { 0, crate.pityAt - 1 } do
	local odds, counts = Rolls.odds(crate, pity), { 0, 0, 0, 0, 0 }
	for i = 0, 9999 do
		local r = Rolls.pick(odds, (i + 0.5) / 10000)
		counts[r] += 1
	end
	for rarity = 1, 5 do
		check(
			math.abs(counts[rarity] / 100 - odds[rarity]) < 0.02,
			"rolled equals shown " .. rarity
		)
	end
end
for _, id in Rolls.parts() do
	check(string.sub(id, 1, 5) ~= "cube_", "no crusher cubes in a crate")
end
check(Rolls.odds(crate, crate.pityAt - 1)[3] == 0, "pity roll is Epic or better")
check(#Rolls.describe(crate, 0) == 8, "five rarities, parts, condition, guarantee")

local function newData()
	return {
		bolts = 0,
		rolls = { pity = {}, log = {} },
		items = {},
		stash = {},
		lostFound = {},
		worldParts = {},
		unlocks = {},
	}
end
local function player()
	return { SetAttribute = function() end }
end

local p = player()
data = newData()
check(Service.roll(p, "Parts") == nil and #data.stash == 0, "no bolts no part")
check(Bolts.add(p, 500), "given")
check(not Bolts.add(p, -5) and not Bolts.add(p, 1.5) and not Bolts.add(p, 0 / 0), "bad amounts")
check(not Bolts.spend(p, -5) and data.bolts == 500, "cannot spend a negative")
check(
	Service.roll(p, "Nope") == nil and Service.roll(p, 5) == nil and data.bolts == 500,
	"bad crate"
)

-- Junk straight from the RollAction handler (claude C10): wrong types and odd strings never charge, never error.
do
	local junk: { any } = {
		0 / 0,
		math.huge,
		-1,
		true,
		{},
		{ "Parts" },
		function() end,
		string.rep("P", 100000),
		"",
		"parts",
		"PARTS ",
		"__index",
		"ORDER",
		"CRATES",
		Vector3.new(1, 2, 3),
	}
	local startBolts, startStash, startItems = data.bolts, #data.stash, #data.items
	for i, bad in junk do
		check(pcall(Service.action, p, bad, "Parts"), "junk action #" .. i .. " does not error")
		check(pcall(Service.action, p, "roll", bad), "junk crate #" .. i .. " does not error")
		check(pcall(Service.roll, p, bad), "junk roll #" .. i .. " does not error")
	end
	check(pcall(Service.action, p), "missing arguments do not error")
	check(
		data.bolts == startBolts and #data.stash == startStash and #data.items == startItems,
		"junk requests charge nothing and give nothing"
	)
	check(#data.rolls.log == 0, "junk requests write no roll log")
end

local got = Service.roll(p, "Parts")
check(got and got.r == 1 and got.i == "id1" and got.v > 0, "a part with an id")
check(
	data.bolts == 495 and #data.stash == 1 and data.rolls.log[1].id == "id1",
	"charged and logged"
)
for _ = 2, crate.pityAt - 1 do
	check(Service.roll(p, "Parts").r == 1, "commons before the guarantee")
end
check(Service.roll(p, "Parts").r >= crate.pityFloor, "guaranteed roll")
check(data.rolls.pity.Parts == 0, "pity starts over")

while #data.stash < Stash.CAP do
	check(Service.roll(p, "Parts") ~= nil, "room left")
end
local before = data.bolts
check(Service.roll(p, "Parts") == nil and data.bolts == before, "full stash keeps the bolts")
check(#data.rolls.log <= 50, "log is capped")
check(asks == 1, "policy asked once")

data = newData()
data.bolts = 50
restricted = true
check(Service.roll(player(), "Parts") == nil and data.bolts == 50, "restricted never rolls")
restricted, broken = false, true
local q = player()
check(Service.roll(q, "Parts") == nil and data.bolts == 50, "unknown counts as restricted")
broken = false
check(Service.roll(q, "Parts") ~= nil, "a failed check is asked again")
on = false
check(
	Service.roll(q, "Parts") == nil and not Bolts.add(q, 5) and data.bolts == 45,
	"off does nothing"
)

-- Paint crate: an item with its own id, owned paints only, and a part id that survives the trip through the world.
on, roll = true, 0
local Items, Paint = load("Items"), load("Paint")
data = newData()
data.bolts = 20
local prize = Service.roll(player(), "Paint")
check(prize.d == "paint_sandstorm" and prize.i and prize.from == "roll:Paint", "an item with an id")
check(data.bolts == 17 and #data.stash == 0 and #data.items == 1, "charged, in the collection")
check(Items.has(data, "paint_sandstorm") and not Items.has(data, "paint_chrome"), "owns only that")
local msg = Service.action(player(), "roll", "Paint").message
check(msg == "You got Sandstorm paint. Pick it in the Paint menu.", "paint result")
local paint = Rolls.CRATES.Paint
for _, p2 in paint.items do
	local found = false
	for _, colour in Paint.COLORS do
		found = found or colour.requiresItem == p2.id
	end
	check(found, "every paint prize has a colour: " .. p2.id)
end
check(#paint.items == #paint.odds, "one percentage per prize")
data.rolls.pity.Paint = paint.pityAt - 1
check(Service.roll(player(), "Paint").d == "paint_chrome", "guarantee gives the rarest")
while #data.items < Items.CAP do
	Items.add(data, "x", "paint_olive", "test", 0)
end
before = data.bolts
check(
	Service.roll(player(), "Paint") == nil and data.bolts == before,
	"full collection keeps the bolts"
)
check(#Service.action(player(), "open").crates == 2, "two crates on the screen")

data = newData()
data.bolts = 5
local part = Service.roll(player(), "Parts")
local taken = Stash.take(data)
Stash.track(data, taken)
Stash.settle(data, 0)
check(data.stash[1] == part and data.stash[1].i == part.i, "the id stays with the part")
