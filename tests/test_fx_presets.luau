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
local count = FxPlayer.play("sparks", Vector3.new(10, 5, 10), { scale = 1 })
check(count >= 1, "FxPlayer.play returns positive count for sparks")
local moneyCount = FxPlayer.play("moneyPop", Vector3.new(0, 5, 0), { amount = 250 })
check(moneyCount >= 1, "FxPlayer.play returns positive count for moneyPop")
check(FxPlayer.play("missing", nil) == 0, "FxPlayer.play returns 0 for missing preset")
FxPlayer.clearTowBeam()

for _, name in Remotes.NAMES do
	check(name ~= "PlayFx" and name ~= "SpawnFx", "no new FX remote added to Remotes.NAMES")
end
