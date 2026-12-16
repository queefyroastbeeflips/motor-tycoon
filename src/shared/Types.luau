--!strict
-- Shared types. PlayerData is the persisted schema; bump SCHEMA_VERSION on any change and add a migration.

export type PendingJob = {
	output: string, -- material id delivered when finished
	qty: number,
	machineId: string?, -- which machine type ran the job (drives the yard status label)
	machineUid: number?, -- which placed machine ran it (nil for public stations); drives per-machine status
	finishAt: number, -- os.time() when the job completes
}

export type PlacedMachine = {
	uid: number, -- stable id within the player's yard, assigned on placement (v4)
	machineId: string,
	cx: number, -- min-corner cell, 0-indexed
	cz: number,
	rot: number, -- quarter turns 0..3
}

export type Sale = { from: number, to: number, price: number, at: number }

-- Something on the auction house: out of the stash or collection until sold or taken back.
export type Listing = { i: string, kind: string, e: any, price: number, at: number }

export type PartEntry = {
	d: string, -- PartCatalog def id
	r: number, -- rarity 1..5
	i: string?, -- server-made id, set on parts that came from a roll (v11)
	c: number, -- condition 1..4
	v: number, -- sale value, bonuses included, fixed when the part was made
	t: number?, -- os.time() it entered lost and found
	u: string?, -- server-made id given when first shown for sale (v13)
	h: { Sale }?, -- past sales (v13)
	bound: boolean?, -- true: cannot be traded (docs/TRADING_SPEC.md)
}

export type Item = {
	i: string, -- server-made id
	d: string, -- what it is (for paints, Paint.COLORS requiresItem)
	at: number,
	from: string, -- how it was made, for example "roll:Paint"
	h: { Sale }?, -- past sales (v13)
	bound: boolean?, -- true: cannot be traded (docs/TRADING_SPEC.md)
}

export type TradeRecord = {
	day: number, -- UTC day of `count`
	count: number, -- trades finished that day (cap 20)
	played: number, -- seconds played, counted by TradeService while flag trading is on (1 hour gate)
	cool: { [string]: number }, -- "vehicle:<id>" or "skin:<id>" -> os.time() it last changed hands
	acquired: { [string]: number }, -- vehicle id -> os.time() bought with Robux or a promo (7 day hold)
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
		convoyPending: number?, -- convoy share owed from a visit the player left early
		convoyPendingUntil: number?, -- os.time() when that share expires
		barnKeys: number?, -- garage keys held (v10)
		barnKeyDry: number?, -- wrecks stripped since the last key (v10)
		barnOpenedAt: number?, -- os.time() the locked garage was last opened (v10)
		bayStrips: number?, -- wrecks stripped in the player's own Dismantle Bay (title Hauler)
	},
	pendingJobs: { PendingJob }, -- machine jobs in progress; saved so a crash cannot eat input
	truckCargo: { [string]: number }, -- what is in the pickup; survives despawns and rejoins
	plot: {
		placed: { PlacedMachine }, -- yard machines
		pieces: { number }, -- building pieces (v7, Config/Build)
		pieceParts: { [string]: PartEntry }, -- the car part inside a piece, by its number as text (v8)
	},
	tutorial: { done: { [string]: boolean } }, -- completed onboarding objectives (ids from Config/Objectives)
	stash: { PartEntry }, -- stored physical parts (v5)
	lostFound: { PartEntry }, -- overflow, sold at half price after 24 hours (v5)
	worldParts: { PartEntry }, -- parts currently out in the world; put away on the next visit (v5)
	permissions: { allow: { number }, deny: { number } }, -- user ids trusted or blocked on the yard (v6)
	wear: { [string]: number }, -- vehicle id -> wear 0..1 (v17, C108; only used while flag vehicleWear is on)
	restore: { class: string, step: number, parts: { PartEntry } }?, -- the car on the Restoration Bench (v9)
	bolts: number, -- Gold Bolts, the rare currency (v11); only server/Services/Bolts changes it
	rolls: {
		pity: { [string]: number }, -- per crate: rolls since a top outcome
		log: { { id: string, crate: string, item: string, at: number } }, -- the last rolls, for tracing
	},
	items: { Item }, -- owned cosmetics, each with its own id so it can be traced and traded later (v12)
	listings: { Listing }, -- things up for auction (v13)
	auctionDue: number, -- coins from sales, waiting to be collected (v13)
	pinnedGoal: string?, -- the shop item the player is saving for (v14, LAUNCH_SPECS L7)
	settings: { [string]: any }, -- only the settings the player changed (v14, Config/Settings, LAUNCH_SPECS L4)
	jobs: {
		day: number,
		list: { { id: string, target: number, progress: number, claimed: boolean } },
		rerolled: boolean,
	}, -- daily jobs (v16, U5)
	rarityPity: { [string]: number }, -- parts rolled since a Rare or better, per wreck source tier (v15, UPDATE1_SPECS U2)
	trade: TradeRecord?, -- trading counters and cooldowns, made on first use by Config/Trade.ensure (flag trading); no migration needed
}

local Types = {}
Types.SCHEMA_VERSION = 17 -- v2 plot, v3 tutorial, v4 uid, v5 stash, v6 permissions, v7 pieces, v8 piece parts, v9 restore, v10 garage keys, v11 bolts, v12 items, v13 auction, v14 pin and settings, v15 saved part pity, v16 daily jobs, v17 vehicle wear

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
		truckCargo = {},
		plot = { placed = {}, pieces = {}, pieceParts = {} },
		tutorial = { done = {} },
		stash = {},
		lostFound = {},
		worldParts = {},
		bolts = 0,
		rolls = { pity = {}, log = {} },
		items = {},
		listings = {},
		auctionDue = 0,
		settings = {},
		rarityPity = {},
		jobs = { day = 0, list = {}, rerolled = false },
		permissions = { allow = {}, deny = {} },
		wear = {},
	}
end

return Types
