--!strict
-- Shared types. PlayerData is the persisted schema; bump SCHEMA_VERSION on any change and add a migration.

export type PlayerData = {
	schemaVersion: number,
	money: number,
	inventory: { [string]: number }, -- material id -> quantity (bulk, not physical parts)
	unlocks: { [string]: boolean },
	discoveries: { [string]: boolean }, -- personal, permanent
	stats: { salvageDismantled: number, totalEarned: number },
}

local Types = {}
Types.SCHEMA_VERSION = 1

function Types.defaultPlayerData(): PlayerData
	return {
		schemaVersion = Types.SCHEMA_VERSION,
		money = 100,
		inventory = {},
		unlocks = {},
		discoveries = {},
		stats = { salvageDismantled = 0, totalEarned = 0 },
	}
end

return Types
