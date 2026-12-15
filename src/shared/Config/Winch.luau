--!strict
-- Winch and Recovery Dispatch (BUILD_QUEUE_V2 V2-12, MONEY_AND_FUN WN). Pure data and math; WinchService decides.
-- All numbers are TEST VALUES.

local Winch = {}

export type Cable = { id: string, name: string, rating: number, price: number }
export type Site = {
	id: string,
	name: string,
	-- The post you stand at, and where the stuck truck starts. Flat positions, both inside or beside mud.
	postX: number,
	postZ: number,
	wreckX: number,
	wreckZ: number,
	load: number,
	pay: number,
	respawn: number, -- seconds after a recovery before the call comes back
}
export type Meter = { tension: number, snapped: boolean }

-- Weakest first: the last one owned is the one used.
Winch.CABLES = {
	{ id = "WinchRope", name = "Winch Rope", rating = 800, price = 60 },
	{ id = "SteelCable", name = "Steel Cable", rating = 1600, price = 600 },
	{ id = "HeavyWinch", name = "Heavy Winch", rating = 3000, price = 2500 },
} :: { Cable }

Winch.MAX_LENGTH = 60 -- a cable never reaches further than this
Winch.DONE_LENGTH = 9 -- reeled in this close to the post counts as out
Winch.REEL_SPEED = 6 -- studs per second
Winch.POST_RANGE = 20 -- how far from the post you may stand while working the drum
Winch.TRUCK_RANGE = 22 -- how far from your own truck you may stand while winching it

Winch.SNAP = 100
Winch.RISE = 22 -- tension per second when the load equals the cable rating
Winch.FALL = 35 -- tension lost per second while resting
Winch.OVERLOAD_RISE = 50 -- a load over the rating groans for two seconds, then snaps
Winch.BAD_ANGLE = 60 -- degrees between the truck's nose (or tail) and the cable
Winch.BAD_ANGLE_FACTOR = 1.5
Winch.SELF_LOAD_RATIO = 0.4 -- getting your own truck out is always within the rating

Winch.SITES = {
	{
		id = "south_pond",
		name = "Sunk delivery van",
		postX = 85,
		postZ = 120,
		wreckX = 45,
		wreckZ = 120,
		load = 500,
		pay = 80,
		respawn = 240,
	},
	{
		id = "west_bog",
		name = "Bogged pickup",
		postX = -45,
		postZ = 110,
		wreckX = -90,
		wreckZ = 110,
		load = 1200,
		pay = 180,
		respawn = 360,
	},
	{
		id = "far_wallow",
		name = "Stranded dump truck",
		postX = 30,
		postZ = 250,
		wreckX = -20,
		wreckZ = 250,
		load = 2200,
		pay = 320,
		respawn = 600,
	},
} :: { Site }

-- The strongest cable in the unlocks table (owned_<id> keys, as ShopService writes them).
function Winch.best(unlocks: { [string]: boolean }): Cable?
	local found: Cable? = nil
	for _, cable in Winch.CABLES do
		if unlocks["owned_" .. cable.id] then
			found = cable
		end
	end
	return found
end

-- Reel speed tiers (C69): a better cable also reels faster. Used only when flag winchTiers is on; otherwise REEL_SPEED.
Winch.SPEED_MULT = { WinchRope = 1, SteelCable = 1.25, HeavyWinch = 1.5 } :: { [string]: number }
function Winch.reelSpeed(cableId: string?, tiers: boolean): number
	if not tiers or cableId == nil then
		return Winch.REEL_SPEED
	end
	return Winch.REEL_SPEED * (Winch.SPEED_MULT[cableId] or 1)
end

function Winch.cable(id: string): Cable?
	for _, cable in Winch.CABLES do
		if cable.id == id then
			return cable
		end
	end
	return nil
end

function Winch.site(id: string): Site?
	for _, site in Winch.SITES do
		if site.id == id then
			return site
		end
	end
	return nil
end

-- 1 when the cable runs roughly along the truck (front or back), more when it pulls from the side.
-- alignment is the absolute cosine of the angle between the truck's length and the cable.
function Winch.angleFactor(alignment: number): number
	local limit = math.cos(math.rad(Winch.BAD_ANGLE))
	return if math.abs(alignment) >= limit then 1 else Winch.BAD_ANGLE_FACTOR
end

-- One step of the tension meter. `ratio` is load over cable rating.
function Winch.step(
	tension: number,
	seconds: number,
	reeling: boolean,
	ratio: number,
	factor: number
): Meter
	local dt = math.clamp(seconds, 0, 0.5) -- a lag spike must not snap a cable by itself
	if not reeling then
		return { tension = math.max(0, tension - Winch.FALL * dt), snapped = false }
	end
	local rise = if ratio > 1 then Winch.OVERLOAD_RISE else Winch.RISE * ratio * factor
	local value = math.min(Winch.SNAP, tension + rise * dt)
	return { tension = value, snapped = value >= Winch.SNAP }
end

-- C51: bad weather bogs trucks faster, so the call comes back sooner. Pay never changes.
Winch.CALL_SCALE = { Clear = 1, Rain = 0.75, Storm = 0.5 } :: { [string]: number }
Winch.MIN_RESPAWN = 60

-- C75: bad weather strains the rope faster (only when flag ropeStrain is on). Skill still matters: resting drains
-- tension at FALL, so short reels beat a held button. Pay never changes.
Winch.STRAIN_MULT = { Clear = 1, Rain = 1.15, Storm = 1.3 } :: { [string]: number }
function Winch.strainMult(weather: string?, on: boolean): number
	if not on or weather == nil then
		return 1
	end
	return Winch.STRAIN_MULT[weather] or 1
end

function Winch.respawnFor(base: number, weather: string?): number
	local scale = if weather then Winch.CALL_SCALE[weather] else nil
	return math.max(Winch.MIN_RESPAWN, base * (scale or 1))
end

return Winch
