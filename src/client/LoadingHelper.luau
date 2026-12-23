--!strict
-- Pure helpers for LoadingScreen and Starter welcome/respawn UI (G17).
-- Kept free of Roblox runtime waits so unit tests can verify tip rotation,
-- bounded preload ratios, reduced-motion timings, and responsive layout math offline.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guide = require(Shared:WaitForChild("Config"):WaitForChild("Guide"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local LoadingHelper = {}

LoadingHelper.MIN_SECONDS = 2.5 -- long enough to read one tip
LoadingHelper.MAX_SECONDS = 20 -- hard cap: never trap a player behind the loading screen
LoadingHelper.PRELOAD_SOFT_CAP = 8 -- fallback if an external asset stalls while world/character are ready
LoadingHelper.TIP_SECONDS = 4

export type FadeDurations = {
	loadingOut: number,
	respawnIn: number,
	respawnOut: number,
}

export type LoadingLayout = {
	cardWidth: number,
	compact: boolean,
	badgeSize: number,
	titleSize: number,
	subtitleSize: number,
	tipSize: number,
	statusSize: number,
	barHeight: number,
}

export type WelcomeLayout = {
	maxW: number,
	maxH: number,
	compact: boolean,
	titleSize: number,
	bodySize: number,
	hintSize: number,
	buttonHeight: number,
}

local function trim(s: string): string
	local cleaned = string.gsub(s, "^%s+", "")
	cleaned = string.gsub(cleaned, "%s+$", "")
	return cleaned
end

local function clampScale(textScale: number?): number
	if typeof(textScale) ~= "number" or textScale ~= textScale then
		return 1
	end
	return math.clamp(textScale, 0.85, 1.4)
end

-- Combines Config/Guide.STEPS tips with fallback tips from Strings.loadingTips(), deduplicated in order.
function LoadingHelper.buildTips(
	guideSteps: { { title: string?, body: string? } }?,
	fallbackTips: { string }?
): { string }
	local out: { string } = {}
	local seen: { [string]: boolean } = {}

	local function push(text: string)
		local cleaned = trim(text)
		if cleaned ~= "" and not seen[cleaned] then
			seen[cleaned] = true
			table.insert(out, cleaned)
		end
	end

	local steps: { { title: string?, body: string? } } = if guideSteps ~= nil
		then guideSteps
		else Guide.STEPS :: any
	for i = 1, #steps do
		local step = steps[i]
		local body = if typeof(step.body) == "string" then trim(step.body) else ""
		local title = if typeof(step.title) == "string" then trim(step.title) else ""
		if title ~= "" and body ~= "" then
			push(title .. ": " .. body)
		elseif body ~= "" then
			push(body)
		elseif title ~= "" then
			push(title)
		end
	end

	local extras: { string } = if fallbackTips ~= nil
		then fallbackTips
		else Strings.loadingTips() :: any
	for i = 1, #extras do
		local tip = extras[i]
		if typeof(tip) == "string" then
			push(tip)
		end
	end

	if #out == 0 then
		table.insert(out, "Salvage wrecks, haul loads, and upgrade your yard.")
	end
	return out
end

-- Advances a 1-based tip index cleanly within 1..count.
function LoadingHelper.nextTipIndex(currentIndex: number, count: number): number
	if count <= 0 then
		return 1
	end
	local idx = math.floor(currentIndex)
	if idx < 1 or idx >= count then
		return 1
	end
	return idx + 1
end

-- Safely reads a tip from a list by 1-based index, wrapping if out of bounds.
function LoadingHelper.tipAt(tips: { string }, index: number): string
	local count = #tips
	if count == 0 then
		return ""
	end
	local idx = ((math.floor(index) - 1) % count) + 1
	return tips[idx]
end

-- Bounded [0, 1] preload ratio for ContentProvider:PreloadAsync progress.
function LoadingHelper.preloadRatio(loaded: number, total: number): number
	if typeof(total) ~= "number" or total ~= total or total <= 0 then
		return 1
	end
	if typeof(loaded) ~= "number" or loaded ~= loaded or loaded <= 0 then
		return 0
	end
	return math.clamp(loaded / total, 0, 1)
end

-- Bounded [0, 1] loading progress combining asset preload, minimum tip window, and hard cap.
function LoadingHelper.computeProgress(
	loaded: number,
	total: number,
	elapsed: number,
	minSeconds: number,
	maxSeconds: number,
	isReady: boolean
): number
	local safeElapsed = if typeof(elapsed) == "number" and elapsed == elapsed
		then math.max(0, elapsed)
		else 0
	local safeMin = if typeof(minSeconds) == "number" and minSeconds == minSeconds
		then math.max(0, minSeconds)
		else 0
	local safeMax = if typeof(maxSeconds) == "number" and maxSeconds == maxSeconds
		then math.max(0.001, maxSeconds)
		else LoadingHelper.MAX_SECONDS

	local assetRatio = LoadingHelper.preloadRatio(loaded, total)
	if safeElapsed >= safeMax or (isReady and assetRatio >= 1 and safeElapsed >= safeMin) then
		return 1
	end

	local minRatio = if safeMin > 0 then math.clamp(safeElapsed / safeMin, 0, 1) else 1
	local maxRatio = math.clamp(safeElapsed / safeMax, 0, 1)
	local blended = math.max(assetRatio * 0.75 + minRatio * 0.25, maxRatio * 0.95)
	return math.clamp(math.min(blended, 0.98), 0, 1)
end

-- Returns true once the loading screen can dismiss cleanly (or must dismiss at maxSeconds).
function LoadingHelper.shouldDismiss(
	elapsed: number,
	minSeconds: number,
	maxSeconds: number,
	isReady: boolean,
	preloadDone: boolean?
): boolean
	local safeElapsed = if typeof(elapsed) == "number" and elapsed == elapsed
		then math.max(0, elapsed)
		else 0
	if safeElapsed >= maxSeconds then
		return true
	end
	local assetsReady = if preloadDone == nil then true else preloadDone
	return safeElapsed >= minSeconds and isReady and assetsReady
end

-- Fade timings for loading dismiss and respawn transitions, honoring reduced motion.
function LoadingHelper.fadeDurations(reducedMotion: boolean): FadeDurations
	if reducedMotion then
		return {
			loadingOut = 0.08,
			respawnIn = 0.05,
			respawnOut = 0.08,
		}
	end
	return {
		loadingOut = 0.55,
		respawnIn = 0.18,
		respawnOut = 0.35,
	}
end

-- Responsive layout metrics for the loading screen across phone (360x640, 640x360) and desktop (1920x1080).
function LoadingHelper.loadingCardLayout(
	viewportW: number,
	viewportH: number,
	textScale: number?
): LoadingLayout
	local w = if typeof(viewportW) == "number" and viewportW > 100 then viewportW else 1280
	local h = if typeof(viewportH) == "number" and viewportH > 100 then viewportH else 720
	local scale = clampScale(textScale)
	local short = h < 500
	local narrow = w < 500
	local compact = short or narrow

	return {
		cardWidth = math.clamp(math.floor(w * 0.88), 260, 560),
		compact = compact,
		badgeSize = if h < 420 then 48 elseif compact then 56 else 72,
		titleSize = math.clamp(math.floor((if compact then 28 else 40) * scale + 0.5), 22, 48),
		subtitleSize = math.clamp(math.floor((if compact then 13 else 17) * scale + 0.5), 11, 22),
		tipSize = math.clamp(math.floor((if compact then 13 else 16) * scale + 0.5), 12, 22),
		statusSize = math.clamp(math.floor((if compact then 12 else 14) * scale + 0.5), 11, 18),
		barHeight = if short then 10 else 12,
	}
end

-- Responsive layout metrics for the Starter welcome card across 360x640, 640x360, and 1920x1080.
function LoadingHelper.welcomeLayout(
	viewportW: number,
	viewportH: number,
	textScale: number?
): WelcomeLayout
	local w = if typeof(viewportW) == "number" and viewportW > 100 then viewportW else 1280
	local h = if typeof(viewportH) == "number" and viewportH > 100 then viewportH else 720
	local scale = clampScale(textScale)
	local short = h < 500
	local narrow = w < 500
	local compact = short or narrow

	return {
		maxW = if w < 420 then 340 else 460,
		maxH = if h < 420 then 280 elseif compact then 320 else 350,
		compact = compact,
		titleSize = math.clamp(math.floor((if compact then 18 else 22) * scale + 0.5), 15, 28),
		bodySize = math.clamp(math.floor((if compact then 13 else 15) * scale + 0.5), 12, 20),
		hintSize = math.clamp(math.floor((if compact then 12 else 13) * scale + 0.5), 11, 17),
		buttonHeight = if compact then 44 else 46,
	}
end

-- Collects trimmed, deduplicated non-empty audio asset IDs across Audio.IDS and Audio.UI_SOUNDS
-- so Loading.client can preload them via Sound instances (PreloadAsync rejects bare audio ID strings).
function LoadingHelper.collectSoundIds(
	audioIds: { [string]: unknown }?,
	uiSounds: { [string]: unknown }?
): { string }
	local out: { string } = {}
	local seen: { [string]: boolean } = {}

	local function push(raw: unknown)
		if typeof(raw) ~= "string" then
			return
		end
		local cleaned = trim(raw)
		if cleaned ~= "" and not seen[cleaned] then
			seen[cleaned] = true
			table.insert(out, cleaned)
		end
	end

	if typeof(audioIds) == "table" then
		local keys: { string } = {}
		for key in audioIds do
			if typeof(key) == "string" then
				table.insert(keys, key)
			end
		end
		table.sort(keys)
		for _, key in keys do
			push(audioIds[key])
		end
	end

	if typeof(uiSounds) == "table" then
		local keys: { string } = {}
		for key in uiSounds do
			if typeof(key) == "string" then
				table.insert(keys, key)
			end
		end
		table.sort(keys)
		for _, key in keys do
			local spec = uiSounds[key]
			if typeof(spec) == "table" then
				push((spec :: { [string]: unknown }).id)
			end
		end
	end

	return out
end

return LoadingHelper
