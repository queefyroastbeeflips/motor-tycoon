--!strict
-- Restore (BUILD_QUEUE_V2 V2-10): what a restoration needs and what the finished car is worth, as data plus pure
-- functions. Design: docs/DESIGN/ROUTES_AND_RECIPES.md section 5. All numbers are TEST VALUES.

local PartCatalog = require(script.Parent.PartCatalog)

export type Candidate = {
	uid: number,
	defId: string,
	rarity: number,
	condition: number,
	value: number,
}
export type Slot = { id: string, count: number }
export type Plan = {
	class: string,
	uids: { number },
	chosen: { Candidate },
	stars: number,
	price: number,
}

local Restore = {}

Restore.STEPS =
	{ "Fit the frame", "Fit the engine", "Fit the wheels", "Fit the body", "Fit the glass" }
Restore.STEP_SECONDS = 10
Restore.MIN_CONDITION = 2 -- Worn
Restore.PRICE_MULT = 2.2
Restore.STAR_MULT = { 0.8, 1, 1.3, 1.8, 2.5 }

-- A car frame; bus and industrial frames are too big.
Restore.FRAMES = { "van_frame", "pickup_frame", "classic_frame" }

-- Parts besides the frame. Richest car first: that is the order they are tried in.
Restore.ORDER = { "Classic", "SUV", "Pickup", "Van", "Sedan", "Compact" }

local function slot(id: string, count: number?): Slot
	return { id = id, count = count or 1 }
end

Restore.NEEDS = {
	Compact = {
		slot("compact_engine"),
		slot("compact_wheels"),
		slot("compact_hood"),
		slot("compact_door", 2),
		slot("compact_glass"),
	},
	Sedan = {
		slot("sedan_engine"),
		slot("sedan_wheels"),
		slot("sedan_hood"),
		slot("sedan_door", 2),
		slot("sedan_trunk"),
		slot("sedan_seats"),
		slot("sedan_glass"),
	},
	SUV = {
		slot("suv_engine"),
		slot("suv_wheels"),
		slot("suv_hood"),
		slot("suv_door", 2),
		slot("suv_roof"),
		slot("suv_seats"),
		slot("suv_glass"),
	},
	Van = {
		slot("van_engine"),
		slot("van_wheels"),
		slot("van_door", 2),
		slot("van_panels"),
		slot("van_glass"),
	},
	Pickup = {
		slot("pickup_engine"),
		slot("pickup_wheels"),
		slot("pickup_hood"),
		slot("pickup_door", 2),
		slot("pickup_panels"),
	},
	Classic = {
		slot("classic_engine"),
		slot("classic_panels"),
		slot("classic_interior"),
		slot("classic_trim"),
		slot("classic_badge"),
	},
} :: { [string]: { Slot } }

-- 1..5 stars: the average of (rarity + condition) / 2 over every part, rounded half up.
-- Each part needs .rarity and .condition (a Candidate has them).
function Restore.stars(parts: { any }): number
	if #parts == 0 then
		return 1
	end
	local sum = 0
	for _, part in parts do
		sum += (part.rarity + part.condition) / 2
	end
	return math.clamp(math.floor(sum / #parts + 0.5), 1, 5)
end

-- Each part needs .rarity, .condition and .value.
function Restore.price(parts: { any }): number
	local total = 0
	for _, part in parts do
		total += part.value
	end
	return math.floor(total * Restore.PRICE_MULT * Restore.STAR_MULT[Restore.stars(parts)] + 0.5)
end

-- The most valuable parts that fill one slot, skipping any already used.
local function take(
	candidates: { Candidate },
	used: { [number]: boolean },
	fits: (string) -> boolean,
	count: number,
	into: { Candidate }
): number
	local found: { Candidate } = {}
	for _, candidate in candidates do
		if
			not used[candidate.uid]
			and candidate.condition >= Restore.MIN_CONDITION
			and fits(candidate.defId)
		then
			table.insert(found, candidate)
		end
	end
	table.sort(found, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.uid < b.uid
	end)
	for i = 1, math.min(count, #found) do
		used[found[i].uid] = true
		table.insert(into, found[i])
	end
	return math.max(0, count - #found)
end

local function tryClass(
	class: string,
	candidates: { Candidate }
): ({ Candidate }, { string }, number)
	local used: { [number]: boolean } = {}
	local chosen: { Candidate } = {}
	local missing: { string } = {}
	local short = take(candidates, used, function(id)
		return table.find(Restore.FRAMES, id) ~= nil
	end, 1, chosen)
	if short > 0 then
		table.insert(missing, "a car Frame (Van, Pickup or Classic)")
	end
	local lacking = short
	for _, need in Restore.NEEDS[class] do
		local left = take(candidates, used, function(id)
			return id == need.id
		end, need.count, chosen)
		if left > 0 then
			lacking += left
			local name = PartCatalog.byId[need.id].name
			table.insert(missing, if left > 1 then `{left}x {name}` else name)
		end
	end
	return chosen, missing, lacking
end

-- The richest car these parts make, or nil plus what the nearest car still needs.
function Restore.plan(candidates: { Candidate }): (Plan?, string)
	local nearest, nearestMissing, nearestScore = "Sedan", {} :: { string }, -1
	for _, class in Restore.ORDER do
		local chosen, missing, lacking = tryClass(class, candidates)
		if lacking == 0 then
			local uids = {}
			for _, part in chosen do
				table.insert(uids, part.uid)
			end
			return {
				class = class,
				uids = uids,
				chosen = chosen,
				stars = Restore.stars(chosen),
				price = Restore.price(chosen),
			},
				""
		end
		local score = #chosen / (#chosen + lacking)
		if score > nearestScore then
			nearest, nearestMissing, nearestScore = class, missing, score
		end
	end
	if nearestScore <= 0 then
		return nil, "Bring a car Frame and the parts of one car, all Worn or better."
	end
	return nil,
		`For a {nearest} you still need: {table.concat(nearestMissing, ", ")} (Worn or better).`
end

return Restore
