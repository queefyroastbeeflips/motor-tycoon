--!strict
-- Every sound id in one table, easy to swap. Built-in rbxasset:// sounds are placeholders; put real Roblox audio ids
-- here ("rbxassetid://123") when the owner supplies them. An empty string means silent.
-- Pitch and volume numbers are test values.

local Audio = {}

Audio.IDS = {
	engine = "rbxasset://sounds/bass.mp3", -- looped, pitch follows speed (placeholder tone)
	uiClick = "rbxasset://sounds/button.wav",
	toggle = "rbxasset://sounds/switch.wav",
	celebrate = "rbxasset://sounds/victory.wav", -- first sale banner (placeholder)
	impact = "rbxasset://sounds/impact_water.mp3", -- hard collision thud (placeholder)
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
