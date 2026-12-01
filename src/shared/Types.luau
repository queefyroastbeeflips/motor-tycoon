--!strict
-- Shared types. PlayerData is the persisted schema; bump SCHEMA_VERSION on any change and add a migration.

export type PendingJob = {
	output: string, -- material id delivered when finished
	qty: number,
	machineId: string?, -- which machine type ran the job (drives the yard status label)
	finishAt: number, -- os.time() when the job completes
}

export type PlacedMachine = {
	machineId: string,
	cx: number, -- min-corner cell, 0-indexed
	cz: number,
	rot: number, -- quarter turns 0..3
}

export type PlayerData = {
	schemaVersion: number,
	money: number,
	inventory: { [string]: number }, -- material id -> quantity (bulk, not physical parts)
	unlocks: { [string]: boolean },
	discoveries: { [string]: boolean }, -- personal, permanent
	stats: {
		salvageDismantled: number,
		totalEarned: number,
		contractsDone: number?,
		classicAt: number?, -- os.time() of the last finished classic restoration (24h cooldown)
	},
	pendingJobs: { PendingJob }, -- machine jobs in progress; saved so a crash cannot eat input
	plot: { placed: { PlacedMachine } }, -- machines placed in the personal yard
	tutorial: { done: { [string]: boolean } }, -- completed onboarding objectives (ids from Config/Objectives)
}

local Types = {}
Types.SCHEMA_VERSION = 3 -- v2 adds plot, v3 adds tutorial (migrate() fills missing top-level fields)

function Types.defaultPlayerData(): PlayerData
	return {
		schemaVersion = Types.SCHEMA_VERSION,
		money = 100,
		inventory = {},
		unlocks = {},
		discoveries = {},
		stats = { salvageDismantled = 0, totalEarned = 0 },
		pendingJobs = {},
		plot = { placed = {} },
		tutorial = { done = {} },
	}
end

return Types
