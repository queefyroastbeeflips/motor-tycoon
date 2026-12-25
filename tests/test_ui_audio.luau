-- Offline tests for Audio.UI_SOUNDS placeholders and Audio.classifyNotify feedback routing (G14).
local load = newServer({}, nil)
local Audio = load("Audio")
local UiKit = load("UiKit")

for _, key in { "click", "toggle", "success", "error", "cash" } do
	local spec = Audio.UI_SOUNDS[key]
	check(spec ~= nil, "Audio.UI_SOUNDS has " .. key)
	check(typeof(spec.id) == "string", key .. " id is string")
	check(
		typeof(spec.volume) == "number" and spec.volume > 0 and spec.volume <= 1,
		key .. " volume in (0,1]"
	)
	check(typeof(spec.pitch) == "number" and spec.pitch > 0, key .. " pitch > 0")
end

check(Audio.classifyNotify("Not enough money!") == "error", "not enough -> error")
check(Audio.classifyNotify("Your truck bed is full.") == "error", "full -> error")
check(Audio.classifyNotify("Locked until Tier 2.") == "error", "locked -> error")
check(Audio.classifyNotify("Sold load for +$450!") == "cash", "+$ / sold -> cash")
check(Audio.classifyNotify("Paid $200 bonus.") == "cash", "paid -> cash")
check(Audio.classifyNotify("Bought Cutting Torch!") == "success", "bought -> success")
check(Audio.classifyNotify("Unlocked Tier 1!") == "success", "unlocked -> success")
check(Audio.classifyNotify("Saved settings.") == "info", "neutral toast -> info")

-- UiKit.playFeedback safely no-ops offline when sound ids are placeholders or mocked
UiKit.playFeedback("click")
UiKit.playFeedback("success")
UiKit.playFeedback("error")
UiKit.playFeedback("cash")

-- G112/G116: Interactive gameplay modals & HUD panels wire UiKit.wireFeedback onto controls.
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	for _, scriptName in
		{
			"JobsUi.client.luau",
			"RollUi.client.luau",
			"WinchUi.client.luau",
			"StatsUi.client.luau",
			"TownPerks.client.luau",
			"GoalsBoard.client.luau",
			"TruckHelp.client.luau",
			"AuctionUi.client.luau",
			"TradeUi.client.luau",
			"ConvoyUi.client.luau",
			"AudioFx.client.luau",
			"Headlights.client.luau",
			"Sprint.client.luau",
			"init.client.luau",
		}
	do
		local src = CLIENT_SOURCES[scriptName]
		check(src ~= nil, "audio check source present: " .. scriptName)
		if src then
			check(
				string.find(src, "UiKit.wireFeedback", 1, true) ~= nil,
				scriptName .. " wires UI SFX via UiKit.wireFeedback"
			)
		end
	end
	local initAudioSrc = CLIENT_SOURCES["init.client.luau"] or ""
	check(
		string.find(initAudioSrc, "UiKit.wireFeedback(yardButton", 1, true) ~= nil
			and string.find(initAudioSrc, "UiKit.wireFeedback(yardClose", 1, true) ~= nil
			and string.find(initAudioSrc, "UiKit.wireFeedback(codexButton", 1, true) ~= nil
			and string.find(initAudioSrc, "UiKit.wireFeedback(codexClose", 1, true) ~= nil,
		"init.client.luau wires UI SFX across Yard and Codex opener/close buttons"
	)
	local convoyAudioSrc = CLIENT_SOURCES["ConvoyUi.client.luau"] or ""
	check(
		string.find(convoyAudioSrc, 'UiKit.wireFeedback(hudChip, "click")', 1, true) ~= nil
			and string.find(convoyAudioSrc, 'UiKit.wireFeedback(closeButton, "click")', 1, true) ~= nil
			and string.find(convoyAudioSrc, 'UiKit.wireFeedback(doneButton, "click")', 1, true)
				~= nil,
		"ConvoyUi.client.luau wires click SFX across hudChip, closeButton, and doneButton"
	)
end

local ALL_SOURCES = (getfenv and getfenv(1).ALL_CLIENT_SOURCES)
	or _G.ALL_CLIENT_SOURCES
	or ALL_CLIENT_SOURCES
if type(ALL_SOURCES) == "table" then
	local giSrc = ALL_SOURCES["GarageInspect.luau"]
	check(giSrc ~= nil, "G116 audio check source present: GarageInspect.luau")
	if giSrc then
		check(
			string.find(giSrc, "UiKit.wireFeedback", 1, true) ~= nil,
			"GarageInspect.luau wires UI SFX via UiKit.wireFeedback"
		)
	end
end

-- G156: AudioFx rapid-trigger cue/click debounce, AncestryChanged hook cleanup & PreferredTextSize scaling.
if type(CLIENT_SOURCES) == "table" then
	local audioSrc = CLIENT_SOURCES["AudioFx.client.luau"] or ""
	check(
		string.find(audioSrc, "CUE_MIN_GAP", 1, true) ~= nil
			and string.find(audioSrc, "CLICK_MIN_GAP", 1, true) ~= nil
			and string.find(audioSrc, "hooked[button] = nil", 1, true) ~= nil
			and string.find(audioSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true)
				~= nil,
		"G156: AudioFx debounces rapid cues/clicks, frees destroyed hooks, and scales SoundButton on PreferredTextSize"
	)
	local reportSrc = CLIENT_SOURCES["ReportMenu.client.luau"] or ""
	check(
		string.find(audioSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(audioSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil
			and string.find(reportSrc, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(reportSrc, "UiKit.MIN_BODY_TEXT", 1, true) ~= nil,
		"G179: AudioFx & ReportMenu replace 11 px MIN_READABLE_TEXT with >= 14 px MIN_BODY_TEXT"
	)
end
