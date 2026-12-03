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
	impact = "rbxassetid://101279453194662", -- hard collision thud
} :: { [string]: string }

Audio.ENGINE = {
	idlePitch = 0.5,
	topPitch = 1.6,
	idleVolume = 0.12,
	topVolume = 0.35,
	smoothing = 6, -- higher follows speed faster
}

Audio.MAX_ONE_SHOTS = 6 -- UI and impact sounds playing at once; extras are dropped
Audio.IMPACT_SPEED_DROP = 18 -- studs/s lost in one frame-ish step that counts as a crash

return Audio
