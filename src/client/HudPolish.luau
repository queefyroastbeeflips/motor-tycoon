--!strict
-- Pure helpers for HUD polish (G18): animated cash/XP counter stepping, bounded FIFO toast queue,
-- Config/Progression tier progress ratio, and compact/large HUD sizing metrics.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Progression = require(Shared:WaitForChild("Config"):WaitForChild("Progression"))

local HudPolish = {}

export type ToastItem = {
	text: string,
	kind: string,
}

export type TierEntry = {
	tier: number,
	earned: number,
	message: string?,
}

export type TierProgress = {
	tier: number,
	maxTier: number,
	ratio: number,
	current: number,
	nextTarget: number?,
	isMax: boolean,
}

export type HudMetrics = {
	compact: boolean,
	height: number,
	width: number,
	widthScale: number,
	bottomOffset: number,
	barHeight: number,
	xpHeight: number,
	showXpRow: boolean,
	fontSize: number,
	toggleWidth: number,
	toggleHeight: number,
}

HudPolish.MAX_TOAST_QUEUE = 8
HudPolish.MAX_VISIBLE_TOASTS = 3
HudPolish.TOAST_LIFE_SECONDS = 4
HudPolish.TOAST_HEIGHT = 44
HudPolish.TOAST_GAP = 6
HudPolish.MIN_TOUCH_TARGET = 44

local function isFinite(n: unknown): boolean
	return typeof(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Steps `current` toward `target` by `alpha` in [0, 1], snapping cleanly when close.
function HudPolish.animateStep(current: number, target: number, alpha: number): number
	local from = if isFinite(current) then current else 0
	local to = if isFinite(target) then target else from
	local rawAlpha = if isFinite(alpha) then alpha else 0
	local t = math.clamp(rawAlpha, 0, 1)
	if t >= 1 or math.abs(to - from) <= 1e-4 then
		return to
	end
	if t <= 0 then
		return from
	end
	return from + (to - from) * t
end

-- Quadratic ease-out in [0, 1] for progress/counter transitions.
function HudPolish.easeOutQuad(t: number): number
	local raw = if isFinite(t) then t else 0
	local c = math.clamp(raw, 0, 1)
	return 1 - (1 - c) * (1 - c)
end

-- Frame-rate independent exponential smoothing factor for `dt` seconds.
function HudPolish.counterAlpha(dt: number, speed: number?): number
	local safeDt = if isFinite(dt) and dt > 0 then dt else 0
	local rate = if isFinite(speed) and (speed :: number) > 0 then speed :: number else 10
	return math.clamp(1 - math.exp(-rate * safeDt), 0, 1)
end

-- Bounded FIFO toast enqueue with repeat deduplication against queued and active toasts.
-- Drops oldest queued entry when full so newer unique feedback isn't lost or overlapped.
function HudPolish.enqueueToast(
	queue: { ToastItem },
	text: string,
	kind: string?,
	maxSize: number?,
	activeTexts: { string }?
): boolean
	if typeof(text) ~= "string" or text == "" then
		return false
	end
	for _, existing in queue do
		if existing.text == text then
			return false
		end
	end
	if activeTexts ~= nil then
		for _, activeText in activeTexts do
			if activeText == text then
				return false
			end
		end
	end
	local cap = if isFinite(maxSize) and (maxSize :: number) >= 1
		then math.floor(maxSize :: number)
		else HudPolish.MAX_TOAST_QUEUE
	while #queue >= cap do
		table.remove(queue, 1)
	end
	local tone = if typeof(kind) == "string" and kind ~= "" then kind else "info"
	table.insert(queue, { text = text, kind = tone })
	return true
end

-- Returns true when fewer than MAX_VISIBLE_TOASTS cards are currently on screen.
function HudPolish.canShowToast(activeCount: number): boolean
	return isFinite(activeCount) and activeCount < HudPolish.MAX_VISIBLE_TOASTS
end

-- Pops the oldest queued toast in FIFO order, or nil when empty.
function HudPolish.popToast(queue: { ToastItem }): ToastItem?
	if #queue == 0 then
		return nil
	end
	return table.remove(queue, 1)
end

-- Non-overlapping Y coordinate for active toast slot `slotIndex` (1-based).
function HudPolish.toastSlotTop(
	slotIndex: number,
	baseTop: number?,
	height: number?,
	gap: number?
): number
	local idx = if isFinite(slotIndex) then math.max(1, math.floor(slotIndex)) else 1
	local top = if isFinite(baseTop) then baseTop :: number else 12
	local h = math.max(
		HudPolish.MIN_TOUCH_TARGET,
		if isFinite(height) then height :: number else HudPolish.TOAST_HEIGHT
	)
	local g = math.max(2, if isFinite(gap) then gap :: number else HudPolish.TOAST_GAP)
	return top + (idx - 1) * (h + g)
end

-- Computes current tier and normalized [0, 1] progress ratio toward the next tier in Config/Progression.
function HudPolish.tierProgress(totalEarned: number, progression: { TierEntry }?): TierProgress
	local earned = if isFinite(totalEarned) then math.max(0, totalEarned) else 0
	local source: { TierEntry } = if progression ~= nil then progression else Progression :: any
	local entries: { TierEntry } = {}
	for _, entry in source do
		if isFinite(entry.tier) and isFinite(entry.earned) then
			table.insert(entries, entry)
		end
	end
	table.sort(entries, function(a, b)
		if a.tier == b.tier then
			return a.earned < b.earned
		end
		return a.tier < b.tier
	end)

	if #entries == 0 then
		return {
			tier = 0,
			maxTier = 0,
			ratio = 1,
			current = earned,
			nextTarget = nil,
			isMax = true,
		}
	end

	local currentTier = 0
	local prevThreshold = 0
	local nextThreshold: number? = nil
	local maxTier = entries[#entries].tier

	for _, entry in entries do
		if earned >= entry.earned then
			currentTier = math.max(currentTier, entry.tier)
			prevThreshold = entry.earned
		else
			nextThreshold = entry.earned
			break
		end
	end

	if nextThreshold == nil then
		return {
			tier = currentTier,
			maxTier = maxTier,
			ratio = 1,
			current = earned,
			nextTarget = nil,
			isMax = true,
		}
	end

	local span = math.max(1, (nextThreshold :: number) - prevThreshold)
	local ratio = math.clamp((earned - prevThreshold) / span, 0, 1)
	return {
		tier = currentTier,
		maxTier = maxTier,
		ratio = ratio,
		current = earned,
		nextTarget = nextThreshold,
		isMax = false,
	}
end

-- Returns sizing metrics for Compact vs Large HUD modes across narrow/phone and desktop viewports.
-- Every interactive toggle target keeps >= 44px width and height.
function HudPolish.hudMetrics(compact: boolean, narrow: boolean?): HudMetrics
	local isNarrow = narrow == true
	if compact then
		return {
			compact = true,
			height = if isNarrow then 34 else 40,
			width = if isNarrow then 0 else 560,
			widthScale = if isNarrow then 0.6 else 0,
			bottomOffset = if isNarrow then -64 else -8,
			barHeight = if isNarrow then 26 else 32,
			xpHeight = 4,
			showXpRow = false,
			fontSize = if isNarrow then 12 else 14,
			toggleWidth = if isNarrow then 88 else 112,
			toggleHeight = HudPolish.MIN_TOUCH_TARGET,
		}
	end
	return {
		compact = false,
		height = if isNarrow then 54 else 64,
		width = if isNarrow then 0 else 580,
		widthScale = if isNarrow then 0.6 else 0,
		bottomOffset = if isNarrow then -64 else -8,
		barHeight = if isNarrow then 28 else 34,
		xpHeight = if isNarrow then 18 else 22,
		showXpRow = true,
		fontSize = if isNarrow then 13 else 15,
		toggleWidth = if isNarrow then 88 else 112,
		toggleHeight = HudPolish.MIN_TOUCH_TARGET,
	}
end

return HudPolish
