--!strict
-- BarnKeys (BUILD_QUEUE_V2 V2-15): garage keys from road wrecks, and the locked garage in the hidden barn.
-- Design: docs/DESIGN/PARTS_AND_RARITY.md section 6. All numbers are TEST VALUES.

local PartCatalog = require(script.Parent.PartCatalog)

export type Roll = { defId: string, rarity: number, condition: number }

local BarnKeys = {}

BarnKeys.CHANCE = 0.04 -- per road wreck stripped
BarnKeys.SURE_AFTER = 25 -- the 25th wreck without a key always gives one
BarnKeys.MAX = 3
BarnKeys.TIER = 3 -- source tier D opens at player tier 3 (PROGRESSION doc)
BarnKeys.WINDOW_SECONDS = 12 * 60 * 60 -- one garage per player in this time
BarnKeys.CLASSIC_SHARE = 0.4 -- otherwise a Pickup
BarnKeys.RARITY_FLOOR = 3 -- Rare or better
BarnKeys.FRAME = "pickup_frame" -- every garage holds one for restoring

-- Did this strip turn up a key? dry = strips since the last one. Returns found, new dry count.
function BarnKeys.roll(chance: number, dry: number): (boolean, number)
	if chance < BarnKeys.CHANCE or dry + 1 >= BarnKeys.SURE_AFTER then
		return true, 0
	end
	return false, dry + 1
end

-- What is behind the door. rng is anything with Random's NextNumber().
function BarnKeys.contents(rng: PartCatalog.Rng): (string, { Roll })
	local class = if rng:NextNumber() < BarnKeys.CLASSIC_SHARE then "Classic" else "Pickup"
	local ids = table.clone(PartCatalog.CLASSES[class].parts)
	if not table.find(ids, BarnKeys.FRAME) and class ~= "Classic" then
		table.insert(ids, BarnKeys.FRAME) -- a Classic already has its own frame
	end
	local rolls: { Roll } = {}
	for _, defId in ids do
		table.insert(rolls, {
			defId = defId,
			rarity = math.max(BarnKeys.RARITY_FLOOR, PartCatalog.rollRarity("D", 0, rng)),
			condition = PartCatalog.rollCondition(rng, false, true),
		})
	end
	return class, rolls
end

-- Can the garage be opened right now (key held and the window has passed)? Drives the map ping attribute BarnReady.
function BarnKeys.ready(keys: number, openedAt: number?, now: number): boolean
	return keys >= 1 and now >= (openedAt or 0) + BarnKeys.WINDOW_SECONDS
end

return BarnKeys
