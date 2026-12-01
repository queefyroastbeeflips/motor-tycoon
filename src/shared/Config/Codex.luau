--!strict
-- Salvage Codex: a collection of every material and salvage type. First discovery of each pays a small
-- bonus; completing a group pays a one-time milestone. Saved as discoveries["codex_<id>"] and
-- discoveries["codex_milestone_<n>"] (no schema change). Numbers are test values.

local Codex = {}

export type Group = {
	key: string,
	title: string,
	ids: { string },
	kind: string, -- "material" | "salvage"
	entryBonus: number,
	milestone: number,
	milestoneKey: string,
}

Codex.GROUPS = {
	{
		key = "common",
		title = "Materials",
		kind = "material",
		ids = { "MixedScrap", "SteelSheet", "CopperWire", "SteelBundle", "CopperBundle" },
		entryBonus = 25,
		milestone = 300,
		milestoneKey = "codex_milestone_1",
	},
	{
		key = "salvage",
		title = "Salvage finds",
		kind = "salvage",
		ids = {
			"Appliance",
			"MetalCrate",
			"ElectricalCabinet",
			"CarWreck",
			"PileupWreck",
			"SpillCrate",
		},
		entryBonus = 25,
		milestone = 300,
		milestoneKey = "codex_milestone_2",
	},
	{
		key = "rare",
		title = "Rare finds",
		kind = "material",
		ids = { "ChromeTrim", "GoldWire", "VintageBadge" },
		entryBonus = 100,
		milestone = 2000,
		milestoneKey = "codex_milestone_3",
	},
	{
		key = "mutations",
		title = "Mutations",
		kind = "mutation",
		ids = { "mut_SunBleached", "mut_ChromePlated" },
		entryBonus = 25,
		milestone = 200,
		milestoneKey = "codex_milestone_4",
	},
} :: { Group }

function Codex.discoveryKey(id: string): string
	return "codex_" .. id
end

-- The group that holds this id, or nil.
function Codex.groupOf(id: string): Group?
	for _, group in Codex.GROUPS do
		if table.find(group.ids, id) then
			return group
		end
	end
	return nil
end

return Codex
