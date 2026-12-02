--!strict
-- Salvage Codex: a collection of every material and salvage type. First discovery of each pays a small
-- bonus; completing a group pays a one-time milestone. Saved as discoveries["codex_<id>"] and
-- discoveries["codex_milestone_<n>"] (no schema change). Numbers are test values.

local Landmarks = require(script.Parent.Landmarks)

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
		ids = { "mut_SunBleached", "mut_ChromePlated", "mut_FloodSoaked", "mut_Frosted" },
		entryBonus = 25,
		milestone = 200,
		milestoneKey = "codex_milestone_4",
	},
	{
		key = "conditional",
		title = "Conditional finds",
		kind = "salvage",
		ids = { "NightWreck", "StormWreck", "sinister" },
		entryBonus = 50,
		milestone = 500,
		milestoneKey = "codex_milestone_5",
	},
	{
		key = "secrets",
		title = "Secrets",
		kind = "secret",
		ids = { "BuriedCadillac", "GhostWreck", "SpectralChrome", "RadioWreck" },
		entryBonus = 150,
		milestone = 750,
		milestoneKey = "codex_milestone_6",
	},
	-- Map lane item Z: the nine landmarks (Config/Landmarks). Discovered by walking close (World/LandmarkService).
	{
		key = "places",
		title = "Places",
		kind = "place",
		ids = Landmarks.ids(),
		entryBonus = 50,
		milestone = 300,
		milestoneKey = "codex_milestone_7",
	},
} :: { Group }

-- Names for ids that are not a material, salvage type or mutation, and the spawn condition shown
-- for conditional finds.
Codex.EXTRA_NAMES = {
	sinister = "Sinister Grade",
	BuriedCadillac = "Buried Cadillac",
} :: { [string]: string }
for _, landmark in Landmarks.list do
	Codex.EXTRA_NAMES[landmark.id] = landmark.displayName
end
Codex.CONDITIONS = {
	NightWreck = "Night (20:00-05:00)",
	StormWreck = "Rain or storm",
	sinister = "1 in 100 on a Night or Storm Wreck",
} :: { [string]: string }

-- Entry-count milestones (across every group). Paid once, saved as discoveries[key].
Codex.COUNT_MILESTONES = {
	{ count = 5, money = 150, key = "codex_count_5", text = "Collector (5 entries)" },
	{
		count = 10,
		money = 400,
		key = "codex_count_10",
		text = "Curator (10 entries) - Collector Gold paint unlocked",
	},
	{ count = 15, money = 1000, key = "codex_count_15", text = "Archivist (15 entries)" },
}

-- How many entries this discoveries table holds.
function Codex.countEntries(discoveries: { [string]: boolean }): number
	local n = 0
	for _, group in Codex.GROUPS do
		for _, id in group.ids do
			if discoveries[Codex.discoveryKey(id)] then
				n += 1
			end
		end
	end
	return n
end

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
