--!strict
-- Shared types. PlayerData is the persisted schema; bump SCHEMA_VERSION on any change and add a migration.

export type PendingJob = {
	output: string, -- material id delivered when finished
	qty: number,
	machineId: string?, -- which machine type ran the job (drives the yard status label)
	machineUid: number?, -- which placed machine ran it (nil for public stations); drives per-machine status
	finishAt: number, -- os.time() when the job completes
	batches: number?, -- batches in this job (Processing mastery); missing on old saves
}

export type PlacedMachine = {
	uid: number, -- stable id within the player's yard, assigned on placement (v4)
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
		kgHauled: number?, -- Hauling mastery: weight sold
		batchesDone: number?, -- Processing mastery: machine batches finished
		landmarksFound: number?, -- Exploring mastery (map lane landmarks)
		classicAt: number?, -- os.time() of the last finished classic restoration (24h cooldown)
	},
	pendingJobs: { PendingJob }, -- machine jobs in progress; saved so a crash cannot eat input
	plot: { placed: { PlacedMachine } }, -- machines placed in the personal yard
	tutorial: { done: { [string]: boolean } }, -- completed onboarding objectives (ids from Config/Objectives)
}

local Types = {}
Types.SCHEMA_VERSION = 4 -- v2 adds plot, v3 adds tutorial, v4 adds PlacedMachine.uid (migrate() fills both)

-- Next unused machine uid for a list of placed machines.
function Types.nextUid(placed: { { uid: number? } }): number
	local highest = 0
	for _, p in placed do
		if p.uid and p.uid > highest then
			highest = p.uid
		end
	end
	return highest + 1
end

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
