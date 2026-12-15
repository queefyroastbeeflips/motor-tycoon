--!strict
-- Particle, beam, and popup effect presets (G22) with low-end device scaling.
-- Keeps visual tuning in one shared config table; client FxPlayer/Fx scripts read it without extra remotes.

export type EffectKind = "particle" | "beam" | "popup"

export type EffectPreset = {
	id: string,
	kind: EffectKind,
	color: Color3,
	secondaryColor: Color3?,
	sizeStart: number,
	sizeEnd: number,
	lifetimeMin: number,
	lifetimeMax: number,
	speedMin: number,
	speedMax: number,
	spread: number,
	baseCount: number,
	lightEmission: number,
	beamWidth: number?,
	lowGraphicsZero: boolean?,
}

local Fx = {}

Fx.KEYS = { "dust", "sparks", "smoke", "moneyPop", "towBeam", "levelUp" } :: { string }

Fx.PRESETS = {
	dust = {
		id = "dust",
		kind = "particle",
		color = Color3.fromRGB(196, 176, 140),
		secondaryColor = Color3.fromRGB(130, 108, 78),
		sizeStart = 1.2,
		sizeEnd = 3.6,
		lifetimeMin = 0.55,
		lifetimeMax = 1.05,
		speedMin = 4,
		speedMax = 8,
		spread = 45,
		baseCount = 12,
		lightEmission = 0,
		lowGraphicsZero = true,
	},
	sparks = {
		id = "sparks",
		kind = "particle",
		color = Color3.fromRGB(255, 220, 120),
		secondaryColor = Color3.fromRGB(255, 120, 50),
		sizeStart = 0.45,
		sizeEnd = 0,
		lifetimeMin = 0.3,
		lifetimeMax = 0.65,
		speedMin = 10,
		speedMax = 20,
		spread = 160,
		baseCount = 16,
		lightEmission = 0.65,
		lowGraphicsZero = false,
	},
	smoke = {
		id = "smoke",
		kind = "particle",
		color = Color3.fromRGB(72, 77, 86),
		secondaryColor = Color3.fromRGB(122, 128, 138),
		sizeStart = 1.0,
		sizeEnd = 3.2,
		lifetimeMin = 0.85,
		lifetimeMax = 1.5,
		speedMin = 2,
		speedMax = 5,
		spread = 35,
		baseCount = 10,
		lightEmission = 0,
		lowGraphicsZero = false,
	},
	moneyPop = {
		id = "moneyPop",
		kind = "popup",
		color = Color3.fromRGB(255, 205, 60),
		secondaryColor = Color3.fromRGB(80, 210, 125),
		sizeStart = 0.55,
		sizeEnd = 0,
		lifetimeMin = 0.45,
		lifetimeMax = 0.85,
		speedMin = 6,
		speedMax = 12,
		spread = 110,
		baseCount = 14,
		lightEmission = 0.5,
		lowGraphicsZero = false,
	},
	towBeam = {
		id = "towBeam",
		kind = "beam",
		color = Color3.fromRGB(255, 205, 60),
		secondaryColor = Color3.fromRGB(235, 80, 70),
		sizeStart = 0.36,
		sizeEnd = 0.24,
		lifetimeMin = 0.25,
		lifetimeMax = 0.4,
		speedMin = 0,
		speedMax = 0,
		spread = 0,
		baseCount = 1,
		lightEmission = 0.7,
		beamWidth = 0.36,
		lowGraphicsZero = false,
	},
	levelUp = {
		id = "levelUp",
		kind = "particle",
		color = Color3.fromRGB(255, 205, 60),
		secondaryColor = Color3.fromRGB(110, 198, 255),
		sizeStart = 0.75,
		sizeEnd = 0,
		lifetimeMin = 0.75,
		lifetimeMax = 1.35,
		speedMin = 12,
		speedMax = 24,
		spread = 180,
		baseCount = 26,
		lightEmission = 0.75,
		lowGraphicsZero = false,
	},
} :: { [string]: EffectPreset }

function Fx.get(id: string): EffectPreset?
	return Fx.PRESETS[id]
end

function Fx.isLowEnd(lowGraphics: boolean?, reducedMotion: boolean?): boolean
	return lowGraphics == true or reducedMotion == true
end

function Fx.qualityMultiplier(lowGraphics: boolean?, reducedMotion: boolean?): number
	if lowGraphics == true and reducedMotion == true then
		return 0.2
	elseif lowGraphics == true then
		return 0.35
	elseif reducedMotion == true then
		return 0.4
	end
	return 1
end

function Fx.emitCount(
	id: string,
	lowGraphics: boolean?,
	reducedMotion: boolean?,
	scale: number?
): number
	local preset = Fx.PRESETS[id]
	if not preset then
		return 0
	end
	if preset.lowGraphicsZero == true and lowGraphics == true then
		return 0
	end
	local extraScale = if typeof(scale) == "number" and scale == scale
		then math.clamp(scale, 0.25, 3)
		else 1
	local mult = Fx.qualityMultiplier(lowGraphics, reducedMotion)
	local raw = preset.baseCount * mult * extraScale
	if preset.kind == "beam" then
		return if mult > 0 then 1 else 0
	end
	return math.max(1, math.round(raw))
end

function Fx.towBeamColor(tensionRatio: number, overload: boolean?): Color3
	if overload == true or tensionRatio >= 0.85 then
		return Color3.fromRGB(235, 80, 70)
	elseif tensionRatio >= 0.6 then
		return Color3.fromRGB(245, 175, 55)
	end
	return Color3.fromRGB(255, 215, 95)
end

return Fx
