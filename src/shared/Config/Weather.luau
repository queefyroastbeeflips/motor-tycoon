--!strict
-- Weather states (docs/PLANNER.md item 9). Server rolls the state; the Workspace attributes
-- Weather and MudScale publish it. Rain and storm grow the mud patches (visual slab and speed
-- zone use the same scale). Weather never removes loot.

local Weather = {}

export type State = {
	id: string,
	label: string,
	chance: number, -- weight when rolling the next state
	mudScale: number, -- patch width and depth multiplier
	dim: number, -- client screen darkening 0..1 (cosmetic)
	rain: number, -- client rain particle rate (0 = none)
}

Weather.STATES = {
	Clear = { id = "Clear", label = "Clear", chance = 70, mudScale = 1, dim = 0, rain = 0 },
	Rain = { id = "Rain", label = "Rain", chance = 25, mudScale = 1.25, dim = 0.08, rain = 250 },
	Storm = { id = "Storm", label = "Storm", chance = 5, mudScale = 1.5, dim = 0.16, rain = 700 },
} :: { [string]: State }

Weather.ORDER = { "Clear", "Rain", "Storm" }
Weather.MIN_SECONDS = 360
Weather.MAX_SECONDS = 600

function Weather.mudScaleOf(stateId: string?): number
	local s = if stateId then Weather.STATES[stateId] else nil
	return if s then s.mudScale else 1
end

-- C184: HUD chip text, e.g. "Rain - mud +25%". Clear shows "Clear - mud normal".
function Weather.chipText(stateId: string?): string
	local s = if stateId then Weather.STATES[stateId] else nil
	if not s then
		return ""
	end
	local pct = math.floor((s.mudScale - 1) * 100 + 0.5)
	if pct == 0 then
		return s.label .. " - mud normal"
	end
	return string.format("%s - mud %+d%%", s.label, pct)
end

return Weather
