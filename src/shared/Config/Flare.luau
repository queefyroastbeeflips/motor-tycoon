--!strict
-- Help flare and Mentors (claude C21, UPDATE25_AND_3_SPECS B4 + addendum). Pure rules; nothing is wired in.
-- All numbers are TEST VALUES. The world pays rescuers, never the asker.

local Flare = {}

Flare.COOLDOWN = 180 -- seconds between flares from one player
Flare.EXPIRE = 300 -- an unclosed flare ends after this
Flare.RADIUS = 25 -- studs a rescuer must stay within
Flare.MIN_PRESENCE = 20 -- seconds within the radius before "Thanks!"
Flare.PAY_PER_TIER = 100 -- coins x the rescuer's tier (min 1)
Flare.PAID_PER_HOUR = 5 -- paid rescues per rescuer per hour
Flare.PAIR_PER_DAY = 1 -- paid rescues per asker/helper pair per day
Flare.SAMARITAN_AT = 10
Flare.MENTOR_RANKS = { 5, 25, 100 } :: { number } -- rescues for Mentor I, II, III
Flare.MENTOR_MIN_TIER = 4
Flare.ASKER_MAX_TIER = 2
Flare.REASONS = { "mud", "flipped", "bedFull", "needHand" } :: { string }

export type State = { stuck: boolean, flipped: boolean, bedFull: boolean }

-- Reason is picked by the server, never sent by the client. Priority: mud, flipped, bed full, else needs a hand.
function Flare.reason(s: State): string
	if s.stuck then
		return "mud"
	elseif s.flipped then
		return "flipped"
	elseif s.bedFull then
		return "bedFull"
	end
	return "needHand"
end

function Flare.canFire(lastFiredAt: number?, now: number, hasActive: boolean): boolean
	if hasActive then
		return false
	end
	return lastFiredAt == nil or now - lastFiredAt >= Flare.COOLDOWN
end

-- The asker must have been stuck or stationary, so a moving player cannot farm rescues.
function Flare.askerEligible(stuck: boolean, speed: number): boolean
	return stuck or (speed == speed and speed < 2)
end

function Flare.expired(firedAt: number, now: number): boolean
	return now - firedAt >= Flare.EXPIRE
end

-- A rescuer is anyone (not the asker) who stayed within RADIUS for MIN_PRESENCE seconds. `presence` is seconds.
function Flare.isRescuer(helperId: number, askerId: number, presence: number): boolean
	return helperId ~= askerId and presence == presence and presence >= Flare.MIN_PRESENCE
end

function Flare.pay(helperTier: number): number
	local t = math.clamp(math.floor(helperTier), 1, 5)
	return Flare.PAY_PER_TIER * t
end

-- paidTimes: times this helper was paid (any asker); pairTimes: times this helper was paid by this asker.
function Flare.canPay(paidTimes: { number }, pairTimes: { number }, now: number): (boolean, string?)
	local hour = 0
	for _, t in paidTimes do
		if now - t < 3600 then
			hour += 1
		end
	end
	if hour >= Flare.PAID_PER_HOUR then
		return false, "hourly"
	end
	for _, t in pairTimes do
		if now - t < 86400 then
			return false, "pair"
		end
	end
	return true
end

function Flare.mentorRank(rescues: number): number
	local rank = 0
	for i, need in Flare.MENTOR_RANKS do
		if rescues >= need then
			rank = i
		end
	end
	return rank
end

-- Rescues only count toward Mentor when a tier 4+ player helps a tier 0-2 player.
function Flare.countsForMentor(helperTier: number, askerTier: number): boolean
	return helperTier >= Flare.MENTOR_MIN_TIER and askerTier <= Flare.ASKER_MAX_TIER
end

function Flare.samaritan(rescues: number): boolean
	return rescues >= Flare.SAMARITAN_AT
end

return Flare
