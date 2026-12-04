--!strict
-- Sprint and stamina (BUILD_QUEUE_V2 V2-13, docs/MONEY_AND_FUN.md MV1). Pure rules; numbers are test values.

local Movement = {}

Movement.SPRINT_MULT = 1.4 -- on top of the normal walk speed
Movement.STAMINA = 100
Movement.DRAIN_PER_SECOND = 20 -- five seconds of running from full
Movement.REGEN_PER_SECOND = 12
Movement.RESTART_AT = 25 -- after running dry, wait for this much before running again

export type State = { stamina: number, empty: boolean }

function Movement.new(): State
	return { stamina = Movement.STAMINA, empty = false }
end

-- Advances `state` by `seconds`. `wanting` is the button, `allowed` is on foot with free hands, `moving` is
-- really travelling. Returns whether sprint speed applies now.
function Movement.step(
	state: State,
	seconds: number,
	wanting: boolean,
	allowed: boolean,
	moving: boolean
): boolean
	local sprinting = wanting and allowed and not state.empty
	if sprinting and moving then
		state.stamina = math.max(0, state.stamina - Movement.DRAIN_PER_SECOND * seconds)
		if state.stamina == 0 then
			state.empty = true
			return false
		end
	else
		state.stamina =
			math.min(Movement.STAMINA, state.stamina + Movement.REGEN_PER_SECOND * seconds)
		if state.stamina >= Movement.RESTART_AT then
			state.empty = false
		end
	end
	return sprinting
end

return Movement
