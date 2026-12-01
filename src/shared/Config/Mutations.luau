--!strict
-- Wreck mutations: a salvage object rolls one visible variant when it spawns (and again each respawn).
-- The variant scales that object's normal loot quantities (never rare drops, never contracts) and gets
-- its own Codex entry (id = "mut_<name>"). Server-rolled. Odds and multipliers are test values.
-- Weather-only variants (Flood-Soaked, Frosted) and Barn-Fresh (barn zone only) are not added yet.

local Mutations = {}

export type Mutation = {
	id: string, -- Codex id
	displayName: string,
	multiplier: number,
	chance: number,
	color: Color3,
	material: Enum.Material,
	neon: boolean, -- add a bright trim strip so it reads at 100 studs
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
} :: { Mutation }

function Mutations.byId(id: string): Mutation?
	for _, m in Mutations.LIST do
		if m.id == id then
			return m
		end
	end
	return nil
end

-- Roll once with r in [0,1). Checks the rarest first so the odds stay independent of list order.
function Mutations.roll(r: number, oddsMult: number?): Mutation?
	local sorted = table.clone(Mutations.LIST)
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
