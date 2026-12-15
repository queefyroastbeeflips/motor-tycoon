--!strict
-- C78 speed, teleport and wallet-jump guard. LOG ONLY: nothing here kicks, rolls back or takes money. Pure rules so
-- they are easy to test; MoveGuardService (flag moveGuard) and Ledger (flag walletJump) only write log lines.
local MoveGuard = {}

MoveGuard.MAX_SPEED = 180 -- studs per second over flat ground; fastest vehicle tops out near 55, the rest is slack for falls and tows
MoveGuard.TELEPORT_JUMP = 400 -- studs moved in one sample that no vehicle can cover
MoveGuard.SAMPLE_SECONDS = 1
MoveGuard.STRIKES = 3 -- speed samples in a row before a speed line is logged (one lag spike is ignored)
MoveGuard.GRACE_SECONDS = 5 -- after a server move (spawn, recall, region travel) skip checks
MoveGuard.WALLET_PER_MINUTE = 60000 -- coins earned in 60 s that is worth a log line (top tier hauls are far below this)
MoveGuard.WALLET_LOG_GAP = 120 -- seconds between two wallet lines for one player

export type State = { x: number?, z: number?, t: number?, strikes: number, graceUntil: number }

function MoveGuard.new(): State
	return { x = nil, z = nil, t = nil, strikes = 0, graceUntil = 0 }
end

-- The server just moved this player on purpose (spawn, recall, travel): do not judge the next samples.
function MoveGuard.grace(state: State, now: number)
	state.graceUntil = now + MoveGuard.GRACE_SECONDS
	state.x, state.z, state.t = nil, nil, nil
	state.strikes = 0
end

-- Feed one position sample. Returns nil, "speed" or "teleport" (log it, never act on it).
function MoveGuard.sample(state: State, x: number, z: number, now: number): string?
	if x ~= x or z ~= z or math.abs(x) == math.huge or math.abs(z) == math.huge then
		return "badposition"
	end
	if now < state.graceUntil then
		state.x, state.z, state.t = x, z, now
		return nil
	end
	local px, pz, pt = state.x, state.z, state.t
	state.x, state.z, state.t = x, z, now
	if px == nil or pz == nil or pt == nil or now <= pt then
		return nil
	end
	local dist = math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
	if dist >= MoveGuard.TELEPORT_JUMP and now - pt <= MoveGuard.SAMPLE_SECONDS * 3 then
		state.strikes = 0
		return "teleport"
	end
	if dist / (now - pt) > MoveGuard.MAX_SPEED then
		state.strikes += 1
		if state.strikes >= MoveGuard.STRIKES then
			state.strikes = 0
			return "speed"
		end
		return nil
	end
	state.strikes = 0
	return nil
end

-- Coins earned in the last 60 s from a window of { t, amount } rows (seconds). True when it is over the line.
function MoveGuard.walletJump(
	window: { { t: number, amount: number } },
	now: number
): (boolean, number)
	local sum = 0
	for _, e in window do
		if now - e.t <= 60 then
			sum += e.amount
		end
	end
	return sum > MoveGuard.WALLET_PER_MINUTE, sum
end

return MoveGuard
