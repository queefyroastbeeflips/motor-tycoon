--!strict
-- Headlights and dust (docs/LAUNCH_SPECS.md L3). Pure rules, shared by LightsService (server) and the clients.
-- Lights: the vehicle model's attribute `Lights` (true/false) is the truth; every client draws from it. Auto mode
-- (attribute `LightsAuto` not false, and the owner's "Automatic headlights" setting on) turns them on at dusk and off
-- at dawn. Pressing the Lights button sets LightsAuto = false until the next dusk.
local Headlights = {}

Headlights.DUSK = 18.5 -- Lighting.ClockTime hours (the street props switch on at the same time)
Headlights.DAWN = 6.5
Headlights.RANGE = 70 -- studs the beam reaches
Headlights.BRIGHTNESS = 3
Headlights.ANGLE = 55 -- degrees

-- Dust: rear dust or mud spray while driving fast on soft ground (off at "Low graphics").
Headlights.DUST_SPEED = 15 -- studs/s
Headlights.DUST_MATERIALS = {
	Sand = "dust",
	Ground = "dust",
	Grass = "dust",
	LeafyGrass = "dust",
	Sandstone = "dust",
	Mud = "mud",
} :: { [string]: string }

function Headlights.isNight(clock: number): boolean
	return clock >= Headlights.DUSK or clock < Headlights.DAWN
end

-- What an auto-mode truck's lights should be, or nil when auto mode is off for it (leave the lights alone).
function Headlights.autoState(clock: number, lightsAuto: unknown, ownerAuto: boolean): boolean?
	if lightsAuto == false or not ownerAuto then
		return nil
	end
	return Headlights.isNight(clock)
end

-- "dust", "mud" or nil for a ground material name at a speed.
function Headlights.dustKind(materialName: string, speed: number): string?
	if speed < Headlights.DUST_SPEED then
		return nil
	end
	return Headlights.DUST_MATERIALS[materialName]
end

-- The engine note drops a little with a full bed: PlaybackSpeed x this (1 empty, 0.92 full).
function Headlights.enginePitchFactor(weight: number, capacity: number): number
	if capacity <= 0 then
		return 1
	end
	return 1 - 0.08 * math.clamp(weight / capacity, 0, 1)
end

return Headlights
