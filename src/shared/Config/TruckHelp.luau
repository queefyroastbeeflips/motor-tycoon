--!strict
-- TruckHelp (docs/LAUNCH_SPECS.md L9): the rules for "Flip truck" and "Bring my truck", shared by the server (which
-- decides) and the client (which only shows the button). Pure data and functions so tests can check them.

local TruckHelp = {}

TruckHelp.COOLDOWN = { flip = 10, recall = 45 } :: { [string]: number }
TruckHelp.TIP_UP_Y = 0.5 -- the chassis up-vector's Y below this (more than 60 degrees over) counts as tipped
TruckHelp.MAX_FLIP_SPEED = 5 -- studs per second; a truck still sliding or rolling is not flipped
TruckHelp.FLIP_RANGE = 30 -- studs from the player to the truck for a flip
TruckHelp.RECALL_BEHIND = 12 -- studs behind the player where a recalled truck lands
TruckHelp.LIFT = 3 -- studs above the ground a flipped or recalled truck is placed, so it settles onto its wheels

-- C71 (owner: the game was too easy). Used only when flag recallFee is on; otherwise recall stays free and instant.
TruckHelp.FEE_BASE = 25 -- coins
TruckHelp.FEE_PER_100_STUDS = 10 -- coins per 100 studs between the truck and the player
TruckHelp.FEE_MAX = 400
TruckHelp.FEE_FREE_BELOW = 40 -- a truck this close is free to call (never charge for a shuffle)
TruckHelp.WAIT_SECONDS = 4 -- the truck "drives over": the player must stay put this long
TruckHelp.RECALL_COOLDOWN_FEE = 120 -- cooldown while the fee is on (flag off keeps COOLDOWN.recall)

-- Whole-coin fee for calling a truck `distance` studs away. 0 when close, capped at FEE_MAX.
function TruckHelp.recallFee(distance: number): number
	if distance ~= distance or distance < TruckHelp.FEE_FREE_BELOW then
		return 0
	end
	local fee = TruckHelp.FEE_BASE + math.floor(distance / 100 * TruckHelp.FEE_PER_100_STUDS)
	return math.min(TruckHelp.FEE_MAX, fee)
end

-- Open country is risky: no recall there (walk, winch or earn a flare). Regions have their own roads and are fine.
function TruckHelp.recallAllowed(inRegion: boolean, inMud: boolean): boolean
	return inRegion and not inMud
end

function TruckHelp.isTipped(upY: number): boolean
	return upY < TruckHelp.TIP_UP_Y
end

-- Seconds left before `action` may be used again (0 = ready). lastAt nil means never used.
function TruckHelp.cooldownLeft(action: string, lastAt: number?, now: number): number
	local seconds = TruckHelp.COOLDOWN[action] or 0
	if not lastAt then
		return 0
	end
	return math.max(0, math.ceil(lastAt + seconds - now))
end

-- A flat facing direction from a look vector (a truck on its side or nose can look almost straight up or down).
function TruckHelp.flatFacing(lookX: number, lookZ: number): (number, number)
	local length = math.sqrt(lookX * lookX + lookZ * lookZ)
	if length < 0.1 then
		return 0, -1
	end
	return lookX / length, lookZ / length
end

return TruckHelp
