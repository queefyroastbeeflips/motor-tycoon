--!strict
-- Centralized reduced-motion coordinator (G39).
-- Every client TweenService tween, ParticleEmitter:Emit burst, and celebration burst routes through Motion
-- so enabling Settings.reducedMotion or GuiService.ReducedMotionEnabled disables/snaps motion everywhere.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))

local Motion = {}

export type TweenOptions = {
	player: Player?,
	play: boolean?,
	onComplete: (() -> ())?,
	snapOnReduced: boolean?,
}

export type EmitOptions = {
	player: Player?,
	alreadyScaled: boolean?,
}

-- Returns true when either the player's Settings.reducedMotion flag or OS/engine ReducedMotionEnabled is active.
function Motion.isReduced(playerOverride: Player?): boolean
	local target = playerOverride or Players.LocalPlayer
	if target ~= nil then
		local okSetting, settingVal = pcall(Settings.get, target, "reducedMotion")
		if okSetting and settingVal == true then
			return true
		end
	end
	local okEngine, engineVal = pcall(function()
		return (GuiService :: any).ReducedMotionEnabled
	end)
	return okEngine and engineVal == true
end

-- Creates and plays a tween when motion is enabled, or snaps properties immediately (and invokes onComplete) when reduced.
function Motion.tween(
	instance: Instance,
	info: TweenInfo,
	props: { [string]: any },
	options: TweenOptions?
): Tween?
	local playerOverride = if options then options.player else nil
	if Motion.isReduced(playerOverride) then
		if not options or options.snapOnReduced ~= false then
			for prop, value in props do
				(instance :: any)[prop] = value
			end
		end
		if options and options.onComplete then
			options.onComplete()
		end
		return nil
	end

	local tween = TweenService:Create(instance, info, props)
	if options and options.onComplete then
		tween.Completed:Once(options.onComplete)
	end
	if not options or options.play ~= false then
		tween:Play()
	end
	return tween
end

-- Routes particle bursts through reduced-motion policy. Pass alreadyScaled = true when caller pre-scaled via Config/Fx.
function Motion.emit(emitter: ParticleEmitter, count: number, options: EmitOptions?): number
	if typeof(count) ~= "number" or count <= 0 or count ~= count then
		return 0
	end
	local playerOverride = if options then options.player else nil
	local alreadyScaled = options ~= nil and options.alreadyScaled == true
	if Motion.isReduced(playerOverride) and not alreadyScaled then
		return 0
	end
	local finalCount = math.max(0, math.floor(count))
	if finalCount <= 0 then
		return 0
	end
	emitter:Emit(finalCount)
	return finalCount
end

-- Runs a decorative burst callback only when reduced motion is off; optional onReduced runs instead when reduced.
function Motion.burst(runBurst: () -> (), onReduced: (() -> ())?, playerOverride: Player?): boolean
	if Motion.isReduced(playerOverride) then
		if onReduced then
			onReduced()
		end
		return false
	end
	runBurst()
	return true
end

return Motion
