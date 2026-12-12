--!strict
-- TruckHelp (docs/LAUNCH_SPECS.md L9): the rules for "Flip truck" and "Bring my truck", shared by the server (which
-- decides) and the client (which only shows the button). Pure data and functions so tests can check them.

local TruckHelp = {}

TruckHelp.TRUCK_TAG = "PlayerTruck"
TruckHelp.COOLDOWN = { flip = 10, recall = 45 } :: { [string]: number }
TruckHelp.TIP_UP_Y = 0.5 -- the chassis up-vector's Y below this (more than 60 degrees over) counts as tipped
TruckHelp.MAX_FLIP_SPEED = 5 -- studs per second; a truck still sliding or rolling is not flipped
TruckHelp.FLIP_RANGE = 30 -- studs from the player to the truck for a flip
TruckHelp.RECALL_DISTANCE = 16 -- enough room for the cab without overlapping the player
TruckHelp.RECALL_MAX_STEP = 10 -- skip rooftops and drops relative to the player's feet
TruckHelp.RECALL_MIN_UP = 0.85 -- skip steep ground and walls
TruckHelp.LIFT = 3 -- studs above the ground a flipped or recalled truck is placed, so it settles onto its wheels

function TruckHelp.isTipped(upY: number): boolean
	return upY < TruckHelp.TIP_UP_Y
end

function TruckHelp.isRecallGround(heightDelta: number, upY: number): boolean
	return math.abs(heightDelta) <= TruckHelp.RECALL_MAX_STEP and upY >= TruckHelp.RECALL_MIN_UP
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
