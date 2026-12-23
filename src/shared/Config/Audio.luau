--!strict
-- Every sound id in one table, easy to swap. The engine is still a built-in placeholder; the rest are the owner's CC0
-- uploads (docs/CONTENT/AUDIO_IDS.md).
-- An empty string means silent.
-- Pitch and volume numbers are test values.

local Audio = {}

Audio.IDS = {
	engine = "rbxasset://sounds/bass.mp3", -- looped, pitch follows speed (placeholder tone)
	uiClick = "rbxassetid://120095615441688",
	toggle = "rbxassetid://101600514617108",
	celebrate = "rbxassetid://139913402154578", -- first sale banner
	impact = "rbxassetid://87396909371715", -- hard collision thud
	horn = "", -- truck horn (LAUNCH_SPECS L3): PARKER, paste an approved horn sound id here; "" = no horn yet
} :: { [string]: string }

export type UiSoundSpec = {
	id: string, -- paste rbxassetid://... here to enable this cue; "" = silent placeholder
	volume: number,
	pitch: number,
}

-- Centralized UI feedback placeholders (G14/G52): updating an id here takes effect everywhere via UiKit.playFeedback or AudioFx.
Audio.UI_SOUNDS = {
	click = { id = Audio.IDS.uiClick, volume = 0.35, pitch = 1.0 },
	toggle = { id = Audio.IDS.toggle, volume = 0.4, pitch = 1.0 },
	success = { id = "", volume = 0.55, pitch = 1.0 }, -- placeholder for unlocks, fits, builds, claims, deliveries
	error = { id = "", volume = 0.55, pitch = 1.0 }, -- placeholder for locked items, full cargo, bad inputs, failures
	cash = { id = "", volume = 0.6, pitch = 1.0 }, -- placeholder for sales, payouts, coin gains
	purchase = { id = "", volume = 0.55, pitch = 1.0 }, -- placeholder for shop, parts, decor, and auction purchases
	levelUp = { id = "", volume = 0.65, pitch = 1.0 }, -- placeholder for yard tier advancements
	towHooked = { id = "", volume = 0.5, pitch = 1.0 }, -- placeholder for winch/tow/trailer hook transitions
	stormWind = { id = "", volume = 0.4, pitch = 1.0 }, -- placeholder for storm/dust-storm wind onset cue
} :: { [string]: UiSoundSpec }

function Audio.classifyNotify(text: string): "cash" | "error" | "success" | "info"
	local lower = string.lower(text)
	if
		string.find(lower, "not enough", 1, true)
		or string.find(lower, "can't", 1, true)
		or string.find(lower, "cannot", 1, true)
		or string.find(lower, "full", 1, true)
		or string.find(lower, "too ", 1, true)
		or string.find(lower, "failed", 1, true)
		or string.find(lower, "expired", 1, true)
		or (string.find(lower, "locked", 1, true) and not string.find(lower, "unlocked", 1, true))
	then
		return "error"
	elseif
		string.find(text, "+$", 1, true)
		or string.find(lower, "sold", 1, true)
		or string.find(lower, "paid", 1, true)
	then
		return "cash"
	elseif
		string.find(lower, "unlocked", 1, true)
		or string.find(lower, "complete", 1, true)
		or string.find(lower, "delivered", 1, true)
		or string.find(lower, "bought", 1, true)
		or string.find(lower, "fitted", 1, true)
	then
		return "success"
	end
	return "info"
end

Audio.ENGINE = {
	idlePitch = 0.5,
	topPitch = 1.6,
	idleVolume = 0.12,
	topVolume = 0.35,
	smoothing = 6, -- higher follows speed faster
}

Audio.HORN_RANGE = 120 -- studs; everyone this close hears your horn
Audio.HORN_VOLUME = 0.8

Audio.MAX_ONE_SHOTS = 6 -- UI and impact sounds playing at once; extras are dropped
Audio.IMPACT_SPEED_DROP = 18 -- studs/s lost in one frame-ish step that counts as a crash

return Audio
