--!strict
-- Rumours for the bulletin board beside the Contract Board. Deliberately cryptic: clues, never coordinates, and
-- no number that solves a secret. The board shows two lines a week, chosen by the week number (weeks since 1970).

export type Hint = { id: string, secret: string, text: string }

local Hints = {}

Hints.LIST = {
	{ id = "mud", secret = "Buried Tailfin", text = "Mud remembers what the rain hides." },
	{
		id = "pink",
		secret = "Buried Tailfin",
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
	-- Batch 2 (docs/CONTENT/HINTS_MORE.lua.md, minus the Ghost Car "Dave" line and the Saturday line)
	{
		id = "diggers",
		secret = "Buried Tailfin",
		text = "Diggers swear the ground hums on rainy nights.",
	},
	{
		id = "pinkfin",
		secret = "Buried Tailfin",
		text = "A tail fin the colour of bubblegum, nobody remembers burying it.",
	},
	{ id = "wetmud", secret = "Buried Tailfin", text = "Fresh mud hides what old mud kept." },
	{
		id = "dial",
		secret = "Radio static",
		text = "Turn the dial past the music. That's where it lives.",
	},
	{
		id = "oldsong",
		secret = "Radio static",
		text = "One wreck still plays the last song it heard.",
	},
	{ id = "lateshift", secret = "Radio static", text = "The static gets clearer after dark." },
	{
		id = "empty",
		secret = "Ghost Car",
		text = "Saw a car with nobody in it. It was following me.",
	},
	{ id = "road", secret = "Ghost Car", text = "The highway is longer after midnight." },
	{ id = "hay", secret = "Barn", text = "Farmers hide good things under bad hay." },
	{
		id = "dust",
		secret = "Barn",
		text = "The barn at the edge of the map has been waiting a long time.",
	},
	{
		id = "restore",
		secret = "Barn",
		text = "A little paint and a lot of patience beats a big engine.",
	},
	{ id = "stain", secret = "Sinister", text = "Some rust looks wrong. Trust that feeling." },
	{
		id = "cold",
		secret = "Sinister",
		text = "It only shows up when the sky has something to say.",
	},
	{ id = "paid", secret = "Sinister", text = "It pays well. The first time." },
	{ id = "thunder", secret = "Storm Wreck", text = "Thunder knocks things loose." },
	{
		id = "lightning",
		secret = "Storm Wreck",
		text = "Wrecks fall out of the sky if you wait through a storm.",
	},
	{
		id = "nightshift",
		secret = "Night Wreck",
		text = "The road gives more after dark. It also takes more.",
	},
	{ id = "lantern", secret = "Night Wreck", text = "Bring a light. Bring a friend." },
	{
		id = "sunburn",
		secret = "Mutations",
		text = "Heat does funny things to old paint, and funnier things to its price.",
	},
	{ id = "frozen", secret = "Mutations", text = "Frost makes steel brittle. And valuable." },
	{
		id = "wet",
		secret = "Mutations",
		text = "A flooded car is a bad car. A flooded wreck is a good wreck.",
	},
	{
		id = "shine",
		secret = "Rare finds",
		text = "If it shines brighter than it should, check it twice.",
	},
	{ id = "convoy", secret = "Convoy", text = "Big orders need more hands than yours." },
	{
		id = "pile",
		secret = "Highway Pileup",
		text = "Something happened on the highway. Bring a truck.",
	},
	{ id = "torch", secret = "Tools", text = "A torch is faster than patience." },
	{
		id = "detector",
		secret = "Buried Tailfin",
		text = "Miller sells a gadget that listens to the ground.",
	},
	{
		id = "pines",
		secret = "Pine Ridge",
		text = "The forest roads are slow, but nobody has ever left empty-handed.",
	},
	{
		id = "smoke",
		secret = "Old Smokey",
		text = "Far to the north there is a place that never stops burning.",
	},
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
