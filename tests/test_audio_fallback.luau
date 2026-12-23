-- Offline tests for missing-sound safety and volume/mute fallbacks (G43).
local origNew = Instance.new

local attrs: { [string]: any } = {}
local fakePlayer: any = {
	GetAttribute = function(_, key: string)
		return attrs[key]
	end,
	SetAttribute = function(_, key: string, value: any)
		attrs[key] = value
	end,
}

local sfxGroup: any = nil
local function makeSoundGroup()
	local g: any = {
		Name = "MotorTycoonSfx",
		ClassName = "SoundGroup",
		IsA = function(_, className: string)
			return className == "SoundGroup"
		end,
		Destroy = function()
			if sfxGroup then
				sfxGroup = nil
			end
		end,
	}
	return g
end

sfxGroup = makeSoundGroup()
local fakeSoundService: any = {
	FindFirstChild = function(_, name: string)
		if sfxGroup and sfxGroup.Name == name then
			return sfxGroup
		end
		return nil
	end,
}

local debrisAdded: { { item: any, lifetime: number } } = {}
local fakeDebris: any = {
	AddItem = function(_, item: any, lifetime: number)
		table.insert(debrisAdded, { item = item, lifetime = lifetime })
	end,
}

local load = newServer({}, {
	Players = { LocalPlayer = fakePlayer },
	SoundService = fakeSoundService,
	Debris = fakeDebris,
})

local Audio = load("Audio")
local Settings = load("Settings")
local UiKit = load("UiKit")

local createdSounds: { any } = {}

local function fireEnded(sound: any)
	for _, fn in sound._endedCallbacks do
		fn()
	end
	sound._endedCallbacks = {}
end

Instance.new = function(className: string): any
	if className == "Sound" then
		local endedCallbacks: { () -> () } = {}
		local sound: any = {
			ClassName = "Sound",
			Name = "",
			SoundId = "",
			Volume = 0,
			PlaybackSpeed = 1,
			SoundGroup = nil,
			Parent = nil,
			_played = 0,
			_endedCallbacks = endedCallbacks,
			Ended = {
				Once = function(_, fn: () -> ())
					table.insert(endedCallbacks, fn)
				end,
			},
			Play = function(self: any)
				self._played += 1
			end,
		}
		table.insert(createdSounds, sound)
		return sound
	end
	return origNew(className)
end :: any

local ok, err = pcall(function()
	local origClickSpec = Audio.UI_SOUNDS.click
	local origClickId = origClickSpec.id
	check(typeof(origClickId) == "string" and origClickId ~= "", "click has non-empty sound id")

	-- 1. Nil, empty, nonexistent, and placeholder empty-ID cues must never create Sounds or error.
	attrs[Settings.ATTR .. "sfxVolume"] = 0.8
	attrs.SfxMuted = false

	for _, key in
		{ "click", "toggle", "success", "error", "cash", "purchase", "levelUp", "towHooked" }
	do
		local spec = Audio.UI_SOUNDS[key]
		check(spec ~= nil, "Audio.UI_SOUNDS defines " .. key)
		check(typeof(spec.id) == "string", key .. " id is string")
		check(
			typeof(spec.volume) == "number" and spec.volume > 0 and spec.volume <= 1,
			key .. " volume in (0,1]"
		)
		check(typeof(spec.pitch) == "number" and spec.pitch > 0, key .. " pitch > 0")
	end

	check(Audio.UI_SOUNDS.success.id == "", "success placeholder id starts empty")
	check(Audio.UI_SOUNDS.error.id == "", "error placeholder id starts empty")
	check(Audio.UI_SOUNDS.cash.id == "", "cash placeholder id starts empty")
	check(Audio.UI_SOUNDS.purchase.id == "", "purchase placeholder id starts empty")
	check(Audio.UI_SOUNDS.levelUp.id == "", "levelUp placeholder id starts empty")
	check(Audio.UI_SOUNDS.towHooked.id == "", "towHooked placeholder id starts empty")

	UiKit.playFeedback(nil :: any)
	UiKit.playFeedback("")
	UiKit.playFeedback("nonexistent_cue")
	UiKit.playFeedback("success")
	UiKit.playFeedback("error")
	UiKit.playFeedback("cash")
	UiKit.playFeedback("purchase")
	UiKit.playFeedback("levelUp")
	UiKit.playFeedback("towHooked")
	check(UiKit.notifyFeedback("Unlocked Tier 1!") == "success", "notifyFeedback success")
	check(UiKit.notifyFeedback("Not enough money!") == "error", "notifyFeedback error")
	check(UiKit.notifyFeedback("Sold load for +$450!") == "cash", "notifyFeedback cash")
	check(UiKit.notifyFeedback("Saved settings.") == "info", "notifyFeedback info")
	check(#createdSounds == 0, "placeholder and invalid cues create zero Sound instances")

	-- 2. Mutated Audio.UI_SOUNDS entries (empty, nil, non-string, missing table entry) stay safe.
	Audio.UI_SOUNDS.click.id = ""
	UiKit.playFeedback("click")
	Audio.UI_SOUNDS.click.id = nil :: any
	UiKit.playFeedback("click")
	Audio.UI_SOUNDS.click.id = 12345 :: any
	UiKit.playFeedback("click")
	Audio.UI_SOUNDS.click = nil :: any
	UiKit.playFeedback("click")
	check(
		#createdSounds == 0,
		"mutated empty/invalid UI_SOUNDS entries create zero Sound instances"
	)

	Audio.UI_SOUNDS.click = origClickSpec
	Audio.UI_SOUNDS.click.id = origClickId

	-- 3. sfxVolume = 0 and SfxMuted = true stay completely silent even with a valid click id.
	attrs[Settings.ATTR .. "sfxVolume"] = 0
	attrs.SfxMuted = false
	UiKit.playFeedback("click")
	check(#createdSounds == 0, "sfxVolume = 0 creates zero Sound instances")

	attrs[Settings.ATTR .. "sfxVolume"] = 0.8
	attrs.SfxMuted = true
	UiKit.playFeedback("click")
	check(#createdSounds == 0, "SfxMuted = true creates zero Sound instances")

	attrs[Settings.ATTR .. "sfxVolume"] = 0
	attrs.SfxMuted = true
	UiKit.playFeedback("click")
	check(#createdSounds == 0, "sfxVolume = 0 and SfxMuted = true creates zero Sound instances")

	-- 4. Non-zero sfxVolume with valid id creates & plays Sound safely and attaches SoundGroup.
	attrs[Settings.ATTR .. "sfxVolume"] = 0.5
	attrs.SfxMuted = false
	UiKit.playFeedback("click")
	check(#createdSounds == 1, "valid click with non-zero sfxVolume creates 1 Sound")
	local first = createdSounds[1]
	check(first.Name == "UiFeedback_click", "sound named UiFeedback_click")
	check(first.SoundId == origClickId, "sound uses configured SoundId")
	check(
		math.abs(first.Volume - origClickSpec.volume * 0.5) < 1e-6,
		"sound volume scaled by sfxVolume"
	)
	check(first.PlaybackSpeed == origClickSpec.pitch, "sound uses configured PlaybackSpeed")
	check(first.SoundGroup == sfxGroup, "sound attached to MotorTycoonSfx SoundGroup")
	check(first.Parent == fakeSoundService, "sound parented to SoundService")
	check(first._played == 1, "sound:Play() called once")
	check(
		#debrisAdded == 1 and debrisAdded[1].item == first and debrisAdded[1].lifetime == 3,
		"sound scheduled on Debris"
	)

	-- Verify Ended callback frees active slot and respects MAX_ONE_SHOTS cap.
	fireEnded(first)
	local maxShots = Audio.MAX_ONE_SHOTS or 6
	for _ = 1, maxShots + 2 do
		UiKit.playFeedback("click")
	end
	check(#createdSounds == 1 + maxShots, "MAX_ONE_SHOTS cap prevents extra sounds")
	fireEnded(createdSounds[2])
	UiKit.playFeedback("click")
	check(#createdSounds == 2 + maxShots, "Ended frees slot for next sound")

	-- Clean up SoundGroup and verify playFeedback still works safely when SoundGroup is missing.
	for i = 2, #createdSounds do
		fireEnded(createdSounds[i])
	end
	sfxGroup:Destroy()
	check(fakeSoundService:FindFirstChild("MotorTycoonSfx") == nil, "SoundGroup cleaned up")
	local beforeNoGroup = #createdSounds
	UiKit.playFeedback("click")
	check(#createdSounds == beforeNoGroup + 1, "sound still plays when SoundGroup is absent")
	check(createdSounds[#createdSounds].SoundGroup == nil, "SoundGroup nil when absent")
	fireEnded(createdSounds[#createdSounds])

	-- 4b. G52 cues (purchase, levelUp, towHooked): silent fallback on empty/nil/invalid/muted/zero-volume,
	-- and 1 valid Sound instance created when configured with a test rbxassetid:// and non-zero sfxVolume.
	sfxGroup = makeSoundGroup()
	local g52Cues = { "purchase", "levelUp", "towHooked", "stormWind" }
	for _, cue in g52Cues do
		local origSpec = Audio.UI_SOUNDS[cue]
		local origId = origSpec.id

		attrs[Settings.ATTR .. "sfxVolume"] = 0.8
		attrs.SfxMuted = false
		local beforeInvalid = #createdSounds
		Audio.UI_SOUNDS[cue].id = ""
		UiKit.playFeedback(cue)
		Audio.UI_SOUNDS[cue].id = nil :: any
		UiKit.playFeedback(cue)
		Audio.UI_SOUNDS[cue].id = 12345 :: any
		UiKit.playFeedback(cue)
		Audio.UI_SOUNDS[cue] = nil :: any
		UiKit.playFeedback(cue)
		check(#createdSounds == beforeInvalid, cue .. " empty/nil/invalid creates zero Sounds")

		Audio.UI_SOUNDS[cue] = origSpec
		local testId = "rbxassetid://9990001"
		Audio.UI_SOUNDS[cue].id = testId

		attrs[Settings.ATTR .. "sfxVolume"] = 0
		attrs.SfxMuted = false
		UiKit.playFeedback(cue)
		check(#createdSounds == beforeInvalid, cue .. " with sfxVolume = 0 creates zero Sounds")

		attrs[Settings.ATTR .. "sfxVolume"] = 0.8
		attrs.SfxMuted = true
		UiKit.playFeedback(cue)
		check(#createdSounds == beforeInvalid, cue .. " with SfxMuted = true creates zero Sounds")

		attrs[Settings.ATTR .. "sfxVolume"] = 0.5
		attrs.SfxMuted = false
		UiKit.playFeedback(cue)
		check(
			#createdSounds == beforeInvalid + 1,
			cue .. " with valid test id and non-zero sfxVolume creates 1 Sound"
		)
		local cueSound = createdSounds[#createdSounds]
		check(cueSound.Name == "UiFeedback_" .. cue, cue .. " sound named UiFeedback_" .. cue)
		check(cueSound.SoundId == testId, cue .. " uses configured test SoundId")
		check(
			math.abs(cueSound.Volume - origSpec.volume * 0.5) < 1e-6,
			cue .. " volume scaled by sfxVolume"
		)
		check(cueSound.PlaybackSpeed == origSpec.pitch, cue .. " uses configured pitch")
		check(cueSound.SoundGroup == sfxGroup, cue .. " attached to MotorTycoonSfx SoundGroup")
		check(cueSound.Parent == fakeSoundService, cue .. " parented to SoundService")
		check(cueSound._played == 1, cue .. " sound:Play() called once")

		fireEnded(cueSound)
		Audio.UI_SOUNDS[cue].id = origId
	end
end)

if sfxGroup then
	sfxGroup:Destroy()
end
Instance.new = origNew
if not ok then
	error(err)
end

-- 5. Static safety audit for AudioFx.client.luau hardening.
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" and type(CLIENT_SOURCES["AudioFx.client.luau"]) == "string" then
	local audioFxSrc = CLIENT_SOURCES["AudioFx.client.luau"]
	check(
		string.find(audioFxSrc, 'typeof(id) ~= "string"', 1, true) ~= nil,
		"AudioFx guards non-string sound id"
	)
	check(
		string.find(audioFxSrc, '"%S"', 1, true) ~= nil,
		"AudioFx guards whitespace-only sound id"
	)
	check(
		string.find(audioFxSrc, 'typeof(raw) ~= "number"', 1, true) ~= nil,
		"AudioFx guards non-number sfxVolume"
	)
	check(
		string.find(audioFxSrc, "group.Volume <= 0", 1, true) ~= nil,
		"AudioFx guards zero/negative group volume"
	)
	check(string.find(audioFxSrc, "SfxMuted", 1, true) ~= nil, "AudioFx checks SfxMuted attribute")
	check(string.find(audioFxSrc, '"purchase"', 1, true) ~= nil, "AudioFx hooks purchase cue")
	check(string.find(audioFxSrc, '"levelUp"', 1, true) ~= nil, "AudioFx hooks levelUp cue")
	check(string.find(audioFxSrc, '"towHooked"', 1, true) ~= nil, "AudioFx hooks towHooked cue")
	check(string.find(audioFxSrc, '"stormWind"', 1, true) ~= nil, "AudioFx hooks stormWind cue")
end
