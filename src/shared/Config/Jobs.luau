--!strict
-- Jobs (UPDATE1_SPECS U5, DETAILS_BOOK section 6): Mayor Cho's daily jobs. Pure rules, no Roblox calls, so the
-- offline tests run them. JobService owns the saved state and the remote; this file decides what is offered, how
-- progress counts, and what a claim pays.
-- Money is coins times the tier scale (x1, x3, x8, x20, x50). Pass XP does not exist yet, so a job pays coins only.
-- A job is "wired" when a service reports its event to JobService. Only wired jobs are ever offered; the rest stay in
-- the pool as the list of what still needs a hook (see docs/HANDOFF.md).

export type Job = {
	id: string,
	label: string,
	event: string, -- what JobService.note counts: "strip", "process", "sell_kg"
	types: { [string]: boolean }?, -- for "strip": only these object type ids count
	target: number,
	coins: number,
	minTier: number, -- never offered below this tier (the player could not do it)
	storm: boolean?, -- only on stormy days
	wired: boolean,
	flag: string?, -- only offered while Jobs.FLAGS_ON[flag] is true (JobService copies the live flag in)
}

export type Entry = { id: string, target: number, progress: number, claimed: boolean }
export type State = { day: number, list: { Entry }, rerolled: boolean }

local Jobs = {}

Jobs.COUNT = 3
Jobs.FLAGS_ON = {} :: { [string]: boolean }
Jobs.DAY = 86400
Jobs.TIER_SCALE = { 1, 1, 3, 8, 20, 50 } -- index = tier + 1 (tiers 0 and 1 are x1)

Jobs.POOL = {
	{
		id = "strip_appliances",
		label = "Strip appliances",
		event = "strip",
		types = { Appliance = true },
		target = 5,
		coins = 100,
		minTier = 0,
		wired = true,
	},
	{
		id = "strip_crates",
		label = "Strip crates",
		event = "strip",
		types = { MetalCrate = true },
		target = 8,
		coins = 80,
		minTier = 0,
		wired = true,
	},
	{
		id = "strip_wrecks",
		label = "Strip Car Wrecks",
		event = "strip",
		types = { CarWreck = true, PileupWreck = true },
		target = 3,
		coins = 150,
		minTier = 1,
		wired = true,
	},
	{
		id = "machine_batches",
		label = "Run machine batches",
		event = "process",
		target = 10,
		coins = 120,
		minTier = 1,
		wired = true,
	},
	{
		id = "sell_500",
		label = "Sell 500 kg",
		event = "sell_kg",
		target = 500,
		coins = 200,
		minTier = 0,
		wired = true,
	},
	{
		id = "recover",
		flag = "winch",
		label = "Winch a stuck truck out",
		event = "recover",
		target = 2,
		coins = 180,
		minTier = 1,
		wired = true,
	},
	-- Not wired yet: no service reports these to JobService, so they are never offered.
	{
		id = "sell_wire",
		label = "Sell copper wire",
		event = "sell_wire",
		target = 30,
		coins = 120,
		minTier = 0,
		wired = false,
	},
	{
		id = "full_load",
		label = "Sell a full load",
		event = "full_load",
		target = 1,
		coins = 150,
		minTier = 0,
		wired = false,
	},
	{
		id = "contract",
		label = "Deliver a contract",
		event = "contract",
		target = 1,
		coins = 150,
		minTier = 1,
		wired = false,
	},
	{
		id = "convoy",
		label = "Contribute to a convoy",
		event = "convoy",
		target = 50,
		coins = 150,
		minTier = 1,
		wired = true,
	},
	{
		id = "tow",
		label = "Tow a wreck to your bay",
		event = "tow",
		target = 1,
		coins = 200,
		minTier = 1,
		wired = false,
	},
	{
		id = "rare",
		label = "Find a Rare or better",
		event = "rare",
		target = 1,
		coins = 250,
		minTier = 1,
		wired = false,
	},
	{
		id = "region",
		label = "Visit a region",
		event = "region",
		target = 1,
		coins = 80,
		minTier = 0,
		wired = false,
	},
	{
		id = "storm_strip",
		label = "Strip during a storm",
		event = "storm_strip",
		target = 1,
		coins = 150,
		minTier = 0,
		storm = true,
		wired = false,
	},
	{
		id = "night_strip",
		label = "Strip at night",
		event = "night_strip",
		target = 2,
		coins = 120,
		minTier = 0,
		wired = false,
	},
	{
		id = "combo",
		label = "Reach combo x5",
		event = "combo",
		target = 1,
		coins = 100,
		minTier = 0,
		wired = false,
	},
	{
		id = "jump",
		label = "Land a jump",
		event = "jump",
		target = 1,
		coins = 80,
		minTier = 0,
		wired = false,
	},
	{
		id = "lap",
		label = "Finish a Speedway lap",
		event = "lap",
		target = 1,
		coins = 80,
		minTier = 0,
		wired = false,
	},
	{
		id = "bundle",
		label = "Pick up bundle crates",
		event = "bundle",
		target = 3,
		coins = 100,
		minTier = 0,
		wired = false,
	},
	{
		id = "drive_2mi",
		label = "Drive 2 miles",
		event = "drive",
		target = 2,
		coins = 80,
		minTier = 0,
		wired = false,
	},
} :: { Job }

local byId: { [string]: Job } = {}
for _, job in Jobs.POOL do
	byId[job.id] = job
end

function Jobs.get(id: string): Job?
	return byId[id]
end

function Jobs.dayOf(now: number): number
	return math.floor(now / Jobs.DAY)
end

function Jobs.scale(tier: number?): number
	local t = math.clamp(math.floor(tier or 0), 0, 5)
	return Jobs.TIER_SCALE[t + 1]
end

function Jobs.reward(job: Job, tier: number?): number
	return job.coins * Jobs.scale(tier)
end

-- Small deterministic generator so the same (day, user) always picks the same jobs on every server.
local function hash(a: number, b: number, c: number): number
	local h = (a * 73856093 + b * 19349663 + c * 83492791) % 2147483647
	h = (h * 1103515245 + 12345) % 2147483647
	return h
end

-- Jobs the player could be offered today, in pool order.
function Jobs.eligible(tier: number, stormy: boolean): { Job }
	local list = {}
	for _, job in Jobs.POOL do
		if
			job.wired
			and tier >= job.minTier
			and (stormy or not job.storm)
			and (job.flag == nil or Jobs.FLAGS_ON[job.flag] == true)
		then
			table.insert(list, job)
		end
	end
	return list
end

-- Picks `count` different jobs, skipping ids in `avoid`. salt changes the pick (reroll uses salt 1, 2...).
function Jobs.pick(
	day: number,
	userId: number,
	tier: number,
	stormy: boolean,
	count: number,
	salt: number,
	avoid: { [string]: boolean }?
): { Job }
	local pool = {}
	for _, job in Jobs.eligible(tier, stormy) do
		if not (avoid and avoid[job.id]) then
			table.insert(pool, job)
		end
	end
	local picked = {}
	local h = hash(day, userId, salt)
	while #picked < count and #pool > 0 do
		h = hash(h, userId, #picked + 1)
		local index = (h % #pool) + 1
		table.insert(picked, table.remove(pool, index) :: Job)
	end
	return picked
end

local function entryOf(job: Job): Entry
	return { id = job.id, target = job.target, progress = 0, claimed = false }
end

function Jobs.empty(): State
	return { day = 0, list = {}, rerolled = false }
end

-- Brings the state to `day`. Returns the coins owed for jobs that were finished but never claimed on an earlier day
-- (auto-claimed at the day change: earned rewards are never lost). Unfinished jobs are simply replaced.
function Jobs.rollover(
	state: State,
	day: number,
	userId: number,
	tier: number,
	stormy: boolean
): number
	if state.day == day then
		return 0
	end
	local owed = 0
	for _, entry in state.list do
		local job = byId[entry.id]
		if job and entry.progress >= entry.target and not entry.claimed then
			owed += Jobs.reward(job, tier)
		end
	end
	state.day = day
	state.rerolled = false
	state.list = {}
	for _, job in Jobs.pick(day, userId, tier, stormy, Jobs.COUNT, 0, nil) do
		table.insert(state.list, entryOf(job))
	end
	return owed
end

-- Adds progress for an event. typeId matters for "strip". Returns true if any job moved.
function Jobs.note(state: State, event: string, typeId: string?, amount: number): boolean
	if amount <= 0 then
		return false
	end
	local moved = false
	for _, entry in state.list do
		local job = byId[entry.id]
		if job and job.event == event and not entry.claimed and entry.progress < entry.target then
			if job.types == nil or (typeId ~= nil and job.types[typeId]) then
				entry.progress = math.min(entry.target, entry.progress + amount)
				moved = true
			end
		end
	end
	return moved
end

-- Marks a finished job claimed and returns its coins, or nil (not finished, already claimed, bad index).
function Jobs.claim(state: State, index: number, tier: number): number?
	local entry = state.list[index]
	if not entry or entry.claimed or entry.progress < entry.target then
		return nil
	end
	local job = byId[entry.id]
	if not job then
		return nil
	end
	entry.claimed = true -- before the caller pays, so a job can never pay twice
	return Jobs.reward(job, tier)
end

-- One free reroll a day, only for a job that has no progress and is not claimed. Returns true if it changed.
function Jobs.reroll(
	state: State,
	index: number,
	userId: number,
	tier: number,
	stormy: boolean
): boolean
	local entry = state.list[index]
	if state.rerolled or not entry or entry.claimed or entry.progress > 0 then
		return false
	end
	local avoid: { [string]: boolean } = {}
	for _, other in state.list do
		avoid[other.id] = true
	end
	local fresh = Jobs.pick(state.day, userId, tier, stormy, 1, 1, avoid)[1]
	if not fresh then
		return false
	end
	state.list[index] = entryOf(fresh)
	state.rerolled = true
	return true
end

return Jobs
