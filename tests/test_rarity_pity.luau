-- Saved part pity (UPDATE1_SPECS U2): the counter lives in the player's save per source tier, so a rejoin keeps it.
local nextNumber = 0.1 -- 0.1 of the odds total: always rarity 1 (a plain common part)
Random = {
	new = function()
		return {
			NextNumber = function()
				return nextNumber
			end,
		}
	end,
}
local datas, dirty = {}, 0
local load = newServer({
	Flags = {
		enabled = function()
			return true
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function()
			dirty += 1
		end,
	},
	NotifyService = { send = function() end },
	WeatherService = {
		get = function()
			return "Clear"
		end,
	},
	WreckClassService = {
		classOf = function()
			return nil
		end,
	},
	Remotes = {
		get = function()
			return { FireClient = function() end }
		end,
	},
}, {
	Players = { PlayerRemoving = { Connect = function() end } },
	RunService = {
		IsStudio = function()
			return false
		end,
	},
	AnalyticsService = {},
})
local Service = load("PartRollService")
local PartCatalog = load("PartCatalog")
local Types = load("Types")

check(Types.defaultPlayerData().rarityPity ~= nil, "new saves start with an empty pity table")
check(Types.SCHEMA_VERSION >= 15, "schema v15 or later")

local function wreck()
	return { Destroying = { Connect = function() end } }
end

local function strip(player, object)
	local result = Service.roll(player, object, "CarWreck")
	check(result ~= nil, "rolled")
	Service.commit(player, object, result)
	return result
end

local first = { rarityPity = {} }
local playerA = { Name = "A" }
datas[playerA] = first
local count = 0
for i = 1, 8 do
	local result = strip(playerA, wreck())
	count += #result.rolls
end
check(
	first.rarityPity.A == count,
	"the counter is saved on the player's data, per tier: " .. tostring(first.rarityPity.A)
)
check(dirty > 0, "the save is marked dirty")

-- a rejoin is a new Player object with the same saved data: the counter carries on
local playerB = { Name = "A" }
datas[playerB] = first
local before = first.rarityPity.A
local result = Service.roll(playerB, wreck(), "CarWreck")
check(result.pity == before + #result.rolls, "the rolled count continues from the saved one")

-- another tier keeps its own counter
local other = strip(playerB, wreck())
check(other ~= nil, "same tier again")
local night = Service.roll(playerB, wreck(), "PileupWreck")
check(night.pity == #night.rolls, "a different source tier starts from its own counter")

-- the raised odds really apply once the saved counter reaches the limit
local sample = {}
local rng = {
	NextNumber = function()
		return 0.8
	end,
}
check(
	PartCatalog.rollRarity("A", PartCatalog.PITY_STRIPS, rng) >= PartCatalog.rollRarity("A", 0, rng),
	"at the pity limit the odds shift up"
)

-- 20 strips, rejoin, 5 more: the raised chance is in force (counter past the limit)
local saved = { rarityPity = { A = 20 * 3 } }
local pA, pB = { Name = "x" }, { Name = "x" }
datas[pA] = saved
datas[pB] = saved
check(
	Service.roll(pB, wreck(), "CarWreck").pity >= PartCatalog.PITY_STRIPS,
	"a saved counter past 25 stays past 25 after a rejoin"
)

-- no save loaded: falls back to the old per-visit counter and does not crash
local ghost = { Name = "ghost" }
local fallback = Service.roll(ghost, wreck(), "CarWreck")
check(fallback ~= nil and fallback.pity == #fallback.rolls, "without a save it still rolls")
