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

local activeByInstance: { [Instance]: { [string]: Tween } } = setmetatable({}, { __mode = "k" }) :: any

local function cancelTrackedProps(instance: Instance, props: { [string]: any }?)
	local byProp = activeByInstance[instance]
	if not byProp then
		return
	end
	local cancelled: { [Tween]: boolean } = {}
	if props == nil then
		for prop, tween in byProp do
			byProp[prop] = nil
			if not cancelled[tween] then
				cancelled[tween] = true
				pcall(function()
					tween:Cancel()
				end)
			end
		end
		activeByInstance[instance] = nil
		return
	end
	for prop in props do
		local tween = byProp[prop]
		if tween then
			byProp[prop] = nil
			if not cancelled[tween] then
				cancelled[tween] = true
				pcall(function()
					tween:Cancel()
				end)
			end
		end
	end
	if next(byProp) == nil then
		activeByInstance[instance] = nil
	end
end

-- Cancels any active tracked Motion tweens on `instance` during rapid state transitions or cleanup.
function Motion.cancel(instance: Instance)
	if (instance :: any) == nil then
		return
	end
	cancelTrackedProps(instance, nil)
end

local function isFiniteNumber(value: unknown): boolean
	return typeof(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
end

local function filterGoalProps(props: unknown): { [string]: any }?
	if typeof(props) ~= "table" then
		return nil
	end
	local valid: { [string]: any } = {}
	local hasEntry = false
	for prop, value in props :: { [any]: any } do
		if typeof(prop) == "string" and (typeof(value) ~= "number" or isFiniteNumber(value)) then
			valid[prop] = value
			hasEntry = true
		end
	end
	return if hasEntry then valid else nil
end

local function hasInvalidDuration(info: unknown): boolean
	if info == nil then
		return true
	end
	local infoType = typeof(info)
	if infoType ~= "TweenInfo" and infoType ~= "table" then
		return true
	end
	local timeVal = (info :: any).Time
	if typeof(timeVal) == "number" then
		return not isFiniteNumber(timeVal) or timeVal <= 0
	end
	-- Plain mock tables without a metatable that omit `.Time` have a missing duration;
	-- test-harness `any()` proxies have a metatable and yield a proxy table for `.Time`.
	if infoType == "table" and getmetatable(info :: any) == nil then
		return true
	end
	return false
end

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

-- Creates and plays a tween when motion is enabled, or snaps properties immediately (and invokes onComplete) when reduced or duration is missing/non-positive.
function Motion.tween(
	instance: Instance,
	info: TweenInfo,
	props: { [string]: any },
	options: TweenOptions?
): Tween?
	if (instance :: any) == nil then
		return nil
	end
	local validProps = filterGoalProps(props)
	if validProps == nil then
		return nil
	end

	local playerOverride = if options then options.player else nil
	local reduced = Motion.isReduced(playerOverride)
	if reduced or hasInvalidDuration(info) then
		cancelTrackedProps(instance, validProps)
		if not reduced or not options or options.snapOnReduced ~= false then
			for prop, value in validProps do
				(instance :: any)[prop] = value
			end
		end
		if options and typeof(options.onComplete) == "function" then
			options.onComplete()
		end
		return nil
	end

	cancelTrackedProps(instance, validProps)
	local tween = TweenService:Create(instance, info, validProps)
	local byProp = activeByInstance[instance]
	if not byProp then
		byProp = {}
		activeByInstance[instance] = byProp
	end
	for prop in validProps do
		byProp[prop] = tween
	end
	tween.Completed:Once(function()
		local current = activeByInstance[instance]
		if current then
			for prop in validProps do
				if current[prop] == tween then
					current[prop] = nil
				end
			end
			if next(current) == nil then
				activeByInstance[instance] = nil
			end
		end
		if options and typeof(options.onComplete) == "function" then
			options.onComplete()
		end
	end)
	if not options or options.play ~= false then
		tween:Play()
	end
	return tween
end

-- Routes particle bursts through reduced-motion policy. Pass alreadyScaled = true when caller pre-scaled via Config/Fx.
function Motion.emit(emitter: ParticleEmitter, count: number, options: EmitOptions?): number
	if (emitter :: any) == nil or not isFiniteNumber(count) or count <= 0 then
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
		if typeof(onReduced) == "function" then
			onReduced()
		end
		return false
	end
	if typeof(runBurst) ~= "function" then
		return false
	end
	runBurst()
	return true
end

return Motion
