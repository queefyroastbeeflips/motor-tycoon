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
