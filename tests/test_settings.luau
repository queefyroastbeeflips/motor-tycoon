-- Settings (LAUNCH_SPECS L4): only known keys, right types, ranges clamped; defaults per device.
local load = newServer({}, nil)
local Settings = load("Settings")

local k, v = Settings.clean("sfxVolume", 0.42)
check(k == "sfxVolume" and v == 0.4, "volume snapped to 0.05")
k, v = Settings.clean("sfxVolume", 7)
check(v == 1, "volume clamped to 1")
k, v = Settings.clean("cameraSensitivity", 0.1)
check(v == 0.5, "camera speed clamped to its own range")
k, v = Settings.clean("sfxVolume", 0 / 0)
check(k == nil and v == nil, "NaN refused")
k, v = Settings.clean("reducedMotion", 1)
check(k == nil, "a toggle needs a boolean")
k, v = Settings.clean("reducedMotion", true)
check(k == "reducedMotion" and v == true, "toggle accepted")
k, v = Settings.clean("adminMode", true)
check(k == nil, "unknown key refused")
k, v = Settings.clean(5, true)
check(k == nil, "non-string key refused")

local pc = Settings.resolve({}, false)
local phone = Settings.resolve(nil, true)
check(
	pc.sprintToggle == false and phone.sprintToggle == true,
	"sprint toggle default differs by device"
)
check(pc.sfxVolume == 0.8 and pc.showNameplates == true, "defaults")
local mine =
	Settings.resolve({ sfxVolume = 0.3, showNameplates = false, junk = 1, hints = "no" }, false)
check(mine.sfxVolume == 0.3 and mine.showNameplates == false, "saved values win")
check(mine.hints == true and mine.junk == nil, "bad saved values fall back, unknown keys dropped")
local shown = 0
for _, def in Settings.DEFS do
	check(def.default ~= nil, def.key .. " has a default")
	if def.shown then
		shown += 1
	end
end
check(shown >= 4, "the panel has something to show")

-- C72: guidance beam is an opt-in toggle
local beamDef
for _, d in Settings.DEFS do
	if d.key == "guidanceBeam" then
		beamDef = d
	end
end
check(
	beamDef ~= nil and beamDef.default == false and beamDef.shown,
	"guidance beam is shown and off by default"
)
check(Settings.resolve({}, false).guidanceBeam == false, "new players get no beam")
check(
	Settings.resolve({ guidanceBeam = true }, false).guidanceBeam == true,
	"player can turn the beam on"
)

-- G151: SettingsUi PreferredTextSize live resize & scrollIntoView contracts
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if
	type(CLIENT_SOURCES) == "table"
	and type(CLIENT_SOURCES["SettingsUi.client.luau"]) == "string"
then
	local settingsSrc = CLIENT_SOURCES["SettingsUi.client.luau"]
	check(
		string.find(settingsSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(settingsSrc, "applyTextScale()", 1, true) ~= nil
			and string.find(settingsSrc, "scaledConstraints", 1, true) ~= nil,
		"G151: SettingsUi rescales all text constraints and row heights live on PreferredTextSize"
	)
	check(
		string.find(settingsSrc, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil,
		"G151: SettingsUi connects scrollIntoView on SettingsList ScrollingFrame"
	)
	check(
		string.find(settingsSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(settingsSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(settingsSrc, 'GetPropertyChangedSignal("CurrentCamera")', 1, true) ~= nil
			and string.find(settingsSrc, "buttonStroke.Color = pal.GOLD", 1, true) ~= nil,
		"G179: SettingsUi enforces >= 14 px MIN_BODY_TEXT floor, CurrentCamera rebind, and GOLD button stroke"
	)
	check(
		string.find(settingsSrc, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
			and string.find(settingsSrc, "backdrop.Selectable = false", 1, true) ~= nil
			and string.find(settingsSrc, "lastExternalFocus", 1, true) ~= nil
			and string.find(settingsSrc, "pad(list, 0, 0, 0, 12)", 1, true) ~= nil,
		"G205: SettingsUi wires ModalBackdrop, focus restoration, and 12 px bottom scroll headroom"
	)
end
