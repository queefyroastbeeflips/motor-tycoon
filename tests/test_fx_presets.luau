-- Offline tests for Config/Fx presets, low-end scaling, tow beam tension colors, and FxPlayer safety (G22).
local load = newServer({}, nil)
local Fx = load("Fx")
local FxPlayer = load("FxPlayer")
local Remotes = load("Remotes")

-- 1. All 6 required presets exist with complete positive parameters.
local expectedKeys = { "dust", "sparks", "smoke", "moneyPop", "towBeam", "levelUp" }
check(#Fx.KEYS == #expectedKeys, "Fx.KEYS has all 6 preset names")
for _, key in expectedKeys do
	local preset = Fx.get(key)
	check(preset ~= nil, "missing Fx preset: " .. key)
	check(preset.id == key, key .. " id matches key")
	check(preset.baseCount >= 1, key .. " baseCount >= 1")
	check(
		preset.lifetimeMax >= preset.lifetimeMin and preset.lifetimeMax > 0,
		key .. " lifetime valid"
	)
	check(preset.speedMax >= preset.speedMin and preset.speedMin >= 0, key .. " speed range valid")
end

-- 2. Low-end device settings (lowGraphics / reducedMotion) reduce emitted particle counts.
check(Fx.qualityMultiplier(false, false) == 1, "normal qualityMultiplier == 1")
check(Fx.qualityMultiplier(true, false) < 1, "lowGraphics reduces qualityMultiplier")
check(Fx.qualityMultiplier(false, true) < 1, "reducedMotion reduces qualityMultiplier")
check(
	Fx.qualityMultiplier(true, true) <= Fx.qualityMultiplier(true, false),
	"both lowGraphics + reducedMotion never increases multiplier"
)

-- Dust zeroes out when lowGraphics is true ("Low graphics (no dust)" setting).
check(Fx.emitCount("dust", false, false) > 0, "dust emits normally")
check(Fx.emitCount("dust", true, false) == 0, "dust disabled when lowGraphics=true")
check(
	Fx.emitCount("dust", false, true) < Fx.emitCount("dust", false, false),
	"dust reduced when reducedMotion=true"
)

-- Other presets still scale down on lowGraphics/reducedMotion without dropping to 0 (stay readable).
for _, key in { "sparks", "smoke", "moneyPop", "levelUp" } do
	local normal = Fx.emitCount(key, false, false)
	local low = Fx.emitCount(key, true, false)
	local reduced = Fx.emitCount(key, false, true)
	local both = Fx.emitCount(key, true, true)
	check(low >= 1 and low < normal, key .. " lowGraphics scales count down")
	check(reduced >= 1 and reduced < normal, key .. " reducedMotion scales count down")
	check(
		both >= 1 and both <= low and both <= reduced,
		key .. " combined scaling never exceeds single"
	)
end

check(Fx.emitCount("unknownFx", false, false) == 0, "unknown preset emits 0")
check(Fx.emitCount("towBeam", false, false) == 1, "towBeam stays active")
check(Fx.emitCount("towBeam", true, true) == 1, "towBeam remains visible on low-end")

-- 3. Tow beam overload/high tension shifts beam color without throwing.
local safeCol = Fx.towBeamColor(0.2, false)
local warnCol = Fx.towBeamColor(0.7, false)
local overloadCol = Fx.towBeamColor(0.9, true)
check(
	safeCol ~= nil and warnCol ~= nil and overloadCol ~= nil,
	"towBeamColor returns Color3 values"
)

-- 4. FxPlayer offline API runs safely without errors under the mock harness and does not add new remotes.
FxPlayer.clearAll()
local count = FxPlayer.play("sparks", Vector3.new(10, 5, 10), { scale = 1 })
check(count >= 1, "FxPlayer.play returns positive count for sparks")
local debouncedCount = FxPlayer.play("sparks", Vector3.new(10, 5, 10), { scale = 1 })
check(debouncedCount == 0, "G156: rapid repeat FxPlayer.play is debounced to 0")
local forcedCount = FxPlayer.play("sparks", Vector3.new(10, 5, 10), { scale = 1, force = true })
check(forcedCount >= 1, "G156: force=true bypasses rapid-trigger debounce")
local moneyCount = FxPlayer.play("moneyPop", Vector3.new(0, 5, 0), { amount = 250 })
check(moneyCount >= 1, "FxPlayer.play returns positive count for moneyPop")
check(FxPlayer.play("missing", nil) == 0, "FxPlayer.play returns 0 for missing preset")
check(FxPlayer.activeAnchorCount() >= 2, "G156: active anchors tracked while alive")
FxPlayer.clearAll()
check(FxPlayer.activeAnchorCount() == 0, "G156: clearAll removes all tracked anchors")

for _, name in Remotes.NAMES do
	check(name ~= "PlayFx" and name ~= "SpawnFx", "no new FX remote added to Remotes.NAMES")
end

-- 5. G156: Fx.client & Celebrate ReducedMotion/LowGraphics rapid-trigger debounce and cleanup contracts.
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local fxSrc = CLIENT_SOURCES["Fx.client.luau"] or ""
	check(
		string.find(fxSrc, "lastDismantleAt", 1, true) ~= nil
			and string.find(fxSrc, "lastCelebrateFxAt", 1, true) ~= nil
			and string.find(fxSrc, "isReducedOrLow", 1, true) ~= nil,
		"G156: Fx.client debounces DismantleStep, Celebrate, and adaptive moneyPop"
	)
	local celSrc = CLIENT_SOURCES["Celebrate.client.luau"] or ""
	check(
		string.find(celSrc, "cleanupActiveEffects", 1, true) ~= nil
			and string.find(celSrc, "clearConfetti", 1, true) ~= nil
			and string.find(celSrc, "CELEBRATE_DEBOUNCE", 1, true) ~= nil
			and string.find(celSrc, "onMotionOrGraphicsChanged", 1, true) ~= nil,
		"G156: Celebrate debounces rapid banners and cleans up pulse/sound/confetti on ReducedMotion/LowGraphics"
	)
end

-- G222: FxPlayer MoneyPopGui 1.4x TextWrapped, MaxDistance cap, anchor destroy cleanup & applyPopupPalette()
local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if typeof(ALL_SOURCES) == "table" then
	local fpSrc = ALL_SOURCES["FxPlayer.luau"] or ""
	check(
		#fpSrc > 0
			and string.find(fpSrc, "Color3.fromRGB", 1, true) == nil
			and string.find(fpSrc, "math.clamp(UiKit.textScale(), 1, 1.4)", 1, true) ~= nil
			and string.find(fpSrc, "label.TextWrapped = true", 1, true) ~= nil
			and string.find(fpSrc, "gui.MaxDistance = 80", 1, true) ~= nil
			and string.find(fpSrc, "applyPopupPalette()", 1, true) ~= nil,
		"G222: FxPlayer wraps MoneyPopGui at 1.4x, caps MaxDistance, runs applyPopupPalette(), and has zero raw RGB"
	)
end
