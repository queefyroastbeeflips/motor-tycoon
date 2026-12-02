--!strict
-- Rumours for the bulletin board beside the Contract Board. Deliberately cryptic: clues, never coordinates, and
-- no number that solves a secret. The board shows two lines a week, chosen by the week number (weeks since 1970).

export type Hint = { id: string, secret: string, text: string }

local Hints = {}

Hints.LIST = {
	{ id = "mud", secret = "Buried Cadillac", text = "Mud remembers what the rain hides." },
	{
		id = "pink",
		secret = "Buried Cadillac",
		text = "Something pink sleeps where diggers never look twice.",
	},
	{ id = "static", secret = "Radio static", text = "Static is only a song nobody tuned." },
	{
		id = "talk",
		secret = "Radio static",
		text = "Some wrecks talk, if you stand close and listen late.",
	},
	{ id = "lights", secret = "Ghost Car", text = "Headlights on an empty road. Do not wave." },
	{ id = "door", secret = "Barn", text = "Every old barn keeps one door that rust forgot." },
	{
		id = "pride",
		secret = "Barn",
		text = "A restored classic pays in pride before it pays in cash.",
	},
	{ id = "crate", secret = "Sinister", text = "Not every crate wants to be opened." },
	{ id = "hum", secret = "Sinister", text = "If a wreck hums, walk away. Or do not." },
} :: { Hint }

Hints.PAYOUT = 10 -- first time per hint ("Rumor heard")

function Hints.week(now: number, offset: number?): number
	return math.floor(now / 604800) + (offset or 0)
end

-- The two hints for a week; they never repeat within it and walk through the whole list over time.
function Hints.forWeek(week: number): { Hint }
	local n = #Hints.LIST
	local first = (week * 2) % n
	return { Hints.LIST[first + 1], Hints.LIST[((first + 1) % n) + 1] }
end

function Hints.discoveryKey(id: string): string
	return "hint_" .. id
end

return Hints
