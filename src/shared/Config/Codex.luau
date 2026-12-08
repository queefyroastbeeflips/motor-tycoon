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
		ids = {
			"MixedScrap",
			"SteelSheet",
			"CopperWire",
			"SteelBundle",
			"CopperBundle",
			"Aluminium",
			"AluminiumBundle",
		},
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
	BuriedCadillac = "Buried Tailfin",
} :: { [string]: string }
for _, landmark in Landmarks.list do
	Codex.EXTRA_NAMES[landmark.id] = landmark.displayName
end
Codex.CONDITIONS = {
	NightWreck = "Night (20:00-05:00)",
	StormWreck = "Rain or storm",
	sinister = "1 in 100 on a Night or Storm Wreck",
} :: { [string]: string }

-- One line of flavor per entry, shown under the grid when a found tile is tapped (docs/CONTENT/CODEX_FLAVOR.lua.md).
Codex.FLAVOR = {
	MixedScrap = "Everything that used to be something.",
	SteelSheet = "Flat, cold, honest.",
	CopperWire = "Worth more than it looks. Like most wire.",
	SteelBundle = "Four sheets and a bad attitude.",
	CopperBundle = "Squeezed until it paid more.",
	Aluminium = "Light as a promise. Pine Ridge is full of it.",
	AluminiumBundle = "Soda cans dream of this.",
	ChromeTrim = "Somebody polished this once.",
	GoldWire = "Not actually gold. Almost.",
	VintageBadge = "A name from before the name changed.",
	SpectralChrome = "Cold to the touch. Worth nothing to anyone who is not collecting.",
	Appliance = "It worked fine until it didn't.",
	MetalCrate = "Crates are never empty, only disappointing.",
	ElectricalCabinet = "Humming for no reason.",
	CarWreck = "Heavy, rusty, and full of loot.",
	PileupWreck = "Whatever happened here happened all at once.",
	SpillCrate = "Fell off a truck. Honest.",
	NightWreck = "Showed up after dark. Left the lights on.",
	StormWreck = "The sky delivers.",
	sinister = "You'll know it when you see it. You'll wish you hadn't.",
	mut_SunBleached = "Baked pale and brittle.",
	mut_ChromePlated = "Someone wanted this one to shine.",
	mut_FloodSoaked = "Smells like a pond. Pays like a river.",
	mut_Frosted = "Cold enough to ring when you tap it.",
	BuriedCadillac = "Pink, proud, and underground.",
	GhostWreck = "It was following you the whole time.",
	RadioWreck = "Still playing the last thing it heard.",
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
