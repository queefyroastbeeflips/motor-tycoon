--!strict
-- Pure state-machine helper for bounded HUD cash/XP count-up transitions (G48).
-- Every count-up eases out within <= 0.4 s and snaps immediately when reduced motion is active.

local Motion = require(script.Parent:WaitForChild("Motion"))

local HudCountUp = {}

HudCountUp.MAX_DURATION = 0.4

export type CountUpState = {
	startValue: number,
	currentValue: number,
	targetValue: number,
	elapsed: number,
	duration: number,
	active: boolean,
}

local function isFinite(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
end

-- Creates an idle count-up state initialized to `initialValue` (default 0).
function HudCountUp.new(initialValue: number?): CountUpState
	local start = if isFinite(initialValue) then initialValue :: number else 0
	return {
		startValue = start,
		currentValue = start,
		targetValue = start,
		elapsed = 0,
		duration = 0,
		active = false,
	}
end

-- Computes transition duration scaled by magnitude of `delta`, strictly capped at MAX_DURATION (0.4 s).
function HudCountUp.computeDuration(delta: number): number
	if not isFinite(delta) or delta <= 0 then
		return 0
	end
	return math.clamp(0.12 + 0.07 * math.log10(1 + delta), 0, HudCountUp.MAX_DURATION)
end

-- Updates target value; snaps immediately when reduced motion is active or delta is negligible.
function HudCountUp.setTarget(
	state: CountUpState,
	target: number,
	reducedMotion: boolean?
): CountUpState
	local current = if isFinite(state.currentValue) then state.currentValue else 0
	if not isFinite(target) then
		state.startValue = current
		state.currentValue = current
		state.targetValue = current
		state.elapsed = 0
		state.duration = 0
		state.active = false
		return state
	end

	if reducedMotion == true or Motion.isReduced() then
		state.startValue = target
		state.currentValue = target
		state.targetValue = target
		state.elapsed = 0
		state.duration = 0
		state.active = false
		return state
	end

	if
		state.active
		and state.targetValue == target
		and isFinite(state.duration)
		and state.duration > 0
	then
		return state
	end

	local delta = math.abs(target - current)
	if delta <= 1e-6 then
		state.startValue = target
		state.currentValue = target
		state.targetValue = target
		state.elapsed = 0
		state.duration = 0
		state.active = false
		return state
	end

	local duration = if isFinite(delta)
		then math.min(HudCountUp.MAX_DURATION, HudCountUp.computeDuration(delta))
		else HudCountUp.MAX_DURATION
	state.startValue = current
	state.currentValue = current
	state.targetValue = target
	state.elapsed = 0
	state.duration = duration
	state.active = duration > 0
	if not state.active then
		state.currentValue = target
	end
	return state
end

-- Advances active count-up by `dt` seconds with quadratic ease-out; snaps immediately on reduced motion.
function HudCountUp.step(state: CountUpState, dt: number, reducedMotion: boolean?): number
	local target = if isFinite(state.targetValue) then state.targetValue else 0
	local start = if isFinite(state.startValue) then state.startValue else target
	local current = if isFinite(state.currentValue) then state.currentValue else start
	state.startValue = start
	state.currentValue = current
	state.targetValue = target

	if reducedMotion == true or Motion.isReduced() then
		local cappedDuration = if isFinite(state.duration) and state.duration > 0
			then math.min(HudCountUp.MAX_DURATION, state.duration)
			else 0
		state.currentValue = target
		state.elapsed = cappedDuration
		state.duration = cappedDuration
		state.active = false
		return state.currentValue
	end

	if not state.active then
		return state.currentValue
	end

	local dur = if isFinite(state.duration) and state.duration > 0
		then math.min(HudCountUp.MAX_DURATION, state.duration)
		else 0
	state.duration = dur
	if dur <= 0 then
		state.currentValue = target
		state.elapsed = 0
		state.active = false
		return state.currentValue
	end

	if not isFinite(state.elapsed) or state.elapsed < 0 then
		state.elapsed = 0
	end
	if typeof(dt) ~= "number" or dt ~= dt or dt <= 0 then
		return state.currentValue
	end
	if dt == math.huge then
		state.elapsed = dur
		state.currentValue = target
		state.active = false
		return state.currentValue
	end

	state.elapsed = math.min(dur, state.elapsed + dt)
	if state.elapsed >= dur - 1e-6 then
		state.elapsed = dur
		state.currentValue = target
		state.active = false
		return state.currentValue
	end

	local t = math.clamp(state.elapsed / dur, 0, 1)
	local eased = 1 - (1 - t) * (1 - t)
	local span = target - start
	local nextVal = if isFinite(span)
		then start + span * eased
		else start + (target * 0.5 - start * 0.5) * (2 * eased)
	state.currentValue = if isFinite(nextVal) then nextVal else target
	return state.currentValue
end

-- Immediately settles an in-flight count-up to its finite target (used on rapid ReducedMotion switches).
function HudCountUp.snap(state: CountUpState): number
	local fallback = if isFinite(state.currentValue) then state.currentValue else 0
	local target = if isFinite(state.targetValue) then state.targetValue else fallback
	local cappedDuration = if isFinite(state.duration) and state.duration > 0
		then math.min(HudCountUp.MAX_DURATION, state.duration)
		else 0
	state.startValue = target
	state.currentValue = target
	state.targetValue = target
	state.duration = cappedDuration
	state.elapsed = cappedDuration
	state.active = false
	return target
end

return HudCountUp
