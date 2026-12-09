--!strict
-- Wreck mutations: a salvage object rolls one visible variant when it spawns (and again each respawn).
-- The variant scales that object's normal loot quantities (never rare drops, never contracts) and gets
-- its own Codex entry (id = "mut_<name>"). Server-rolled. Odds and multipliers are test values.
-- Weather variants (planner M2) only roll while their weather is active; a rolled one stays on the object
-- after the weather ends. Expected loot lift: clear 10.5 percent, rain 14.5, storm 16.5 (cap 20).
-- Barn-Fresh (barn zone only) is not added yet.

local Mutations = {}

export type Mutation = {
	id: string, -- Codex id
	displayName: string,
	multiplier: number,
	chance: number,
	color: Color3,
	material: Enum.Material,
	neon: boolean, -- add a bright trim strip so it reads at 100 studs
	trimColor: Color3?, -- neon trim colour (default warm yellow)
	drip: boolean?, -- water drip particles
	glint: boolean?, -- gold sparkles (rare wreck)
	guaranteedRare: boolean?, -- the last strip step always drops one rare part
	weather: { [string]: boolean }?, -- nil = any weather; otherwise only these Weather ids
}

Mutations.MAX_MULTIPLIER = 5

Mutations.LIST = {
	{
		id = "mut_SunBleached",
		displayName = "Sun-Bleached",
		multiplier = 1.5,
		chance = 0.12,
		color = Color3.fromRGB(226, 214, 184),
		material = Enum.Material.Sand,
		neon = false,
	},
	{
		id = "mut_ChromePlated",
		displayName = "Chrome-Plated",
		multiplier = 2.5,
		chance = 0.03,
		color = Color3.fromRGB(205, 215, 225),
		material = Enum.Material.Metal,
		neon = true,
	},
	{
		id = "mut_FloodSoaked",
		displayName = "Flood-Soaked",
		multiplier = 2,
		chance = 0.04,
		color = Color3.fromRGB(45, 55, 60),
		material = Enum.Material.SmoothPlastic,
		neon = false,
		drip = true,
		weather = { Rain = true, Storm = true },
	},
	{
		id = "mut_Frosted",
		displayName = "Frosted",
		multiplier = 2,
		chance = 0.02,
		color = Color3.fromRGB(200, 225, 245),
		material = Enum.Material.Ice,
		neon = true,
		trimColor = Color3.fromRGB(150, 210, 255),
		weather = { Storm = true },
	},
	-- Rare wreck (GAME_BIBLE 23.4, launch "simple version"): never picked by roll (chance 0); rollRareWreck decides.
	{
		id = "mut_RareWreck",
		displayName = "Rare",
		multiplier = 4,
		chance = 0,
		color = Color3.fromRGB(212, 175, 55),
		material = Enum.Material.Metal,
		neon = true,
		trimColor = Color3.fromRGB(255, 215, 90),
		glint = true,
		guaranteedRare = true,
	},
} :: { Mutation }

Mutations.RARE_WRECK_ID = "mut_RareWreck"
Mutations.RARE_WRECK_CHANCE = 1 / 40 -- of plain road wreck spawns (and respawns)
Mutations.RARE_WRECK_TYPES = { CarWreck = true, PileupWreck = true } :: { [string]: boolean }
Mutations.RARE_PARTS = { "ChromeTrim", "GoldWire", "VintageBadge" }

-- Is this spawn a rare wreck? r in [0,1).
function Mutations.rollRareWreck(kind: unknown, r: number): boolean
	return typeof(kind) == "string"
		and Mutations.RARE_WRECK_TYPES[kind] == true
		and r < Mutations.RARE_WRECK_CHANCE
end

function Mutations.byId(id: string): Mutation?
	for _, m in Mutations.LIST do
		if m.id == id then
			return m
		end
	end
	return nil
end

-- Roll once with r in [0,1). Checks the rarest first so the odds stay independent of list order.
function Mutations.roll(r: number, oddsMult: number?, weather: string?): Mutation?
	local sorted = {}
	for _, m in Mutations.LIST do
		if not m.weather or (weather ~= nil and m.weather[weather]) then
			table.insert(sorted, m)
		end
	end
	table.sort(sorted, function(a, b)
		return a.chance < b.chance
	end)
	local acc = 0
	for _, m in sorted do
		acc += m.chance * (oddsMult or 1)
		if r < acc then
			return m
		end
	end
	return nil
end

-- Scale a quantity table (common loot only). Rare ids are passed in `skip`.
function Mutations.scale(
	rewards: { [string]: number },
	mutation: Mutation?,
	skip: (string) -> boolean
)
	if not mutation then
		return
	end
	local mult = math.min(mutation.multiplier, Mutations.MAX_MULTIPLIER)
	for id, qty in rewards do
		if not skip(id) then
			rewards[id] = math.ceil(qty * mult)
		end
	end
end

return Mutations
