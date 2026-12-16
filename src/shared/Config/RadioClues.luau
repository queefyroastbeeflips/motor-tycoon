--!strict
-- C73 radio clues. Pure helpers: turn a wreck spot into a vague spoken clue ("rattling south-west of the Grain Silo,
-- a short walk") instead of exact coordinates. RadioWreckService uses it only when flag radioClues is on. Numbers only
-- (no Vector3) so it is easy to test. +X is east, +Z is north.
local RadioClues = {}

export type Place = { name: string, x: number, z: number }

RadioClues.CLOSE = 60 -- "right by"
RadioClues.NEAR = 150 -- "a short walk"
RadioClues.FAR = 320 -- "a fair way"; beyond this is "out past"
RadioClues.RARE_EVERY = 5 -- about one week in five is a rare, bigger find
RadioClues.RARE_PAY_MULT = 2 -- a rare find pays double (applied by the caller)

local COMPASS =
	{ "east", "north-east", "north", "north-west", "west", "south-west", "south", "south-east" }

function RadioClues.compass(dx: number, dz: number): string
	local deg = math.deg(math.atan2(dz, dx)) % 360
	local index = math.floor((deg + 22.5) / 45) % 8
	return COMPASS[index + 1]
end

function RadioClues.nearest(x: number, z: number, places: { Place }): Place?
	local best: Place? = nil
	local bestD = math.huge
	for _, p in places do
		local d = math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2)
		if d < bestD or (d == bestD and best ~= nil and p.name < best.name) then
			best, bestD = p, d
		end
	end
	return best
end

function RadioClues.distanceWord(d: number): string
	if d <= RadioClues.CLOSE then
		return "right by"
	elseif d <= RadioClues.NEAR then
		return "a short walk"
	elseif d <= RadioClues.FAR then
		return "a fair way"
	end
	return "out past"
end

-- Same answer on every server for the same week.
function RadioClues.isRare(week: number): boolean
	return week % RadioClues.RARE_EVERY == RadioClues.RARE_EVERY - 1
end

-- The spoken clue. Never contains digits, so players explore instead of typing coordinates.
function RadioClues.clue(x: number, z: number, places: { Place }, rare: boolean): string
	local p = RadioClues.nearest(x, z, places)
	if not p then
		return "Static... something rattles out in the open country."
	end
	local dx, dz = x - p.x, z - p.z
	local d = math.sqrt(dx * dx + dz * dz)
	local lead = if rare then "A clear voice, urgent: something big" else "A flat voice: something"
	if d <= RadioClues.CLOSE then
		return string.format("%s rattles right by the %s.", lead, p.name)
	end
	return string.format(
		"%s rattles %s of the %s, %s.",
		lead,
		RadioClues.compass(dx, dz),
		p.name,
		RadioClues.distanceWord(d)
	)
end

-- C122: Dustbowl radio lines. Hand written, no digits, no places or directions, so there is nothing to put on a map.
-- Same line for the same week on every server.
RadioClues.DUSTBOWL = {
	"Static, then a dry voice: the wind out past the ghost town has shifted the sand off something.",
	"A tired voice: heat shimmer, a glint of chrome where the road used to be.",
	"Half a signal: someone saw a roof sticking out of a dune, just before the storm.",
	"A whisper over the hiss: the old gas station sign is still swinging, and so is whatever is parked behind it.",
	"A cracked broadcast: ravens circle the same spot every noon out in the desert.",
	"A flat voice: the storm uncovered tire tracks that end in the middle of nowhere.",
} :: { string }

function RadioClues.dustbowlLine(week: number): string
	local list = RadioClues.DUSTBOWL
	return list[math.abs(math.floor(week)) % #list + 1]
end

-- Every third week the Dustbowl rumour follows the normal clue.
function RadioClues.dustbowlWeek(week: number): boolean
	return week % 3 == 0
end

return RadioClues
