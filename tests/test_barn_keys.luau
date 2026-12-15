-- V2-15: keys are rare but sure in the end, and one key opens one garage per window.
local on, room = true, true
local data, said = nil, nil
local spawned = {}
local roll = 0.9
Random = {
	new = function()
		return {
			NextNumber = function()
				return roll
			end,
		}
	end,
}
local load = newServer({
	Flags = {
		enabled = function()
			return on
		end,
	},
	RateLimit = {},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	NotifyService = {
		send = function(_, text)
			said = text
		end,
	},
	PartWorldService = {
		active = function()
			return true
		end,
		hasRoom = function()
			return room
		end,
		spawnFor = function(_, rolls)
			table.insert(spawned, rolls)
		end,
	},
}, nil)
local Keys, Catalog, Service = load("BarnKeys"), load("PartCatalog"), load("BarnKeyService")

local dry, found = 0, false
for i = 1, Keys.SURE_AFTER do
	found, dry = Keys.roll(0.99, dry)
	check(found == (i == Keys.SURE_AFTER), "key by the " .. i .. "th wreck")
end
check(Keys.roll(0, 0) == true, "a lucky strip finds one")

for _, value in { 0, 0.39, 0.4, 0.99 } do
	roll = value
	local class, rolls = Keys.contents(Random.new())
	check(class == (value < 0.4 and "Classic" or "Pickup"), "class " .. value)
	local frames = 0
	for _, r in rolls do
		check(r.rarity >= 3, "rare or better")
		check(r.condition >= 2, "barn finds are never rusty")
		if Catalog.byId[r.defId].category == "Frame" then
			frames += 1
		end
	end
	check(frames == 1, "one frame")
	check(#rolls <= 12, "fits the loose part cap")
end

local position = setmetatable({}, {
	__sub = function()
		return { Magnitude = 5 }
	end,
	__add = function(a)
		return a
	end,
})
local attrs: { [string]: any } = {}
local player = {
	GetAttribute = function(_, k: string)
		return attrs[k]
	end,
	SetAttribute = function(_, k: string, v: any)
		attrs[k] = v
	end,
	Character = {
		FindFirstChild = function()
			return { Position = position }
		end,
	},
}
data = { stats = {}, unlocks = {} }
roll = 0.99
Service.onStrip(player, "Appliance")
check(data.stats.barnKeyDry == nil, "appliances hold no keys")
roll = 0
for _ = 1, 10 do
	Service.onStrip(player, "CarWreck")
end
check(data.stats.barnKeys == Keys.MAX, "keys are capped")

roll = 0.99
check(not Service.open(player, position, 100000) and #spawned == 0, "needs the tier")
for i = 1, Keys.TIER do
	data.unlocks["tier_" .. i] = true
end
room = false
check(
	not Service.open(player, position, 100000) and data.stats.barnKeys == Keys.MAX,
	"no room keeps the key"
)
room = true
check(Service.open(player, position, 100000) and #spawned == 1, "opens")
check(data.stats.barnKeys == Keys.MAX - 1, "one key used")
check(attrs.BarnKeys == Keys.MAX - 1, "badge attribute follows the key count")
check(not Service.open(player, position, 100000 + 60) and #spawned == 1, "not twice in a window")
check(data.stats.barnKeys == Keys.MAX - 1, "refusal keeps the key")
check(Service.open(player, position, 100000 + Keys.WINDOW_SECONDS), "opens again later")
data.stats.barnKeys = 0
check(not Service.open(player, position, 10 ^ 7), "no key no entry")
check(said == "Locked. Garage keys turn up in car wrecks.", "says why")
on = false
data.stats.barnKeys = 1
check(not Service.open(player, position, 10 ^ 7), "off does nothing")
Service.onStrip(player, "CarWreck")
check(data.stats.barnKeys == 1, "off drops no keys")

-- C60: the parts panel badge reads the player attribute BarnKeys, set when a key is found or spent.
check(
	attrs.BarnKeys == nil or typeof(attrs.BarnKeys) == "number",
	"BarnKeys attribute is a number or unset"
)

-- C67 map ping rules
check(not Keys.ready(0, nil, 1e9), "no key, no ping")
check(Keys.ready(1, nil, 1e9), "key and never opened: ping")
check(not Keys.ready(1, 1000, 1000 + Keys.WINDOW_SECONDS - 1), "window still closed: no ping")
check(Keys.ready(1, 1000, 1000 + Keys.WINDOW_SECONDS), "window open again: ping")
check(
	attrs.BarnReady == nil or typeof(attrs.BarnReady) == "boolean",
	"BarnReady attribute is a boolean or cleared"
)
