--!strict
-- Garage & Vehicle Inspect UI panel (G12 / G26): unified phone-friendly vehicle detail card
-- pulling Config/Vehicles numbers, condition bar, IconSheet icons, fitted parts, paint/skin swatches,
-- nickname preview, and crisp empty & error states with >= 44 px action buttons.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local SkinSwatches = require(script.Parent:WaitForChild("SkinSwatches"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local F = UiKit.FONTS

local GarageInspect = {}
GarageInspect.EMPTY_MESSAGE = "Spawn or select a truck to inspect"
GarageInspect.ERROR_MESSAGE = "Vehicle data unavailable \u{2014} retry"
GarageInspect.MIN_TOUCH_TARGET = 44
GarageInspect.STAT_MAX = {
	speed = 75,
	haul = 2600,
	toughness = 100,
}
GarageInspect.TURNTABLE_SPIN_DPS = 28
GarageInspect.TURNTABLE_STEP_DEG = 45

local selectedSkinId = "base_red"
local selectedPlateIdx = 1

local FALLBACK_STRINGS: { [string]: string } = {
	GARAGE_EMPTY_TITLE = "No active truck",
	GARAGE_EMPTY_BODY = GarageInspect.EMPTY_MESSAGE,
	GARAGE_ERROR_TITLE = "Vehicle data error",
	GARAGE_ERROR_MSG = GarageInspect.ERROR_MESSAGE,
	GARAGE_STAT_TOW = "Tow & Haul",
	GARAGE_REFRESH = "Refresh",
	GARAGE_SKINS_HEADER = "Skin Finishes & Plates",
	GARAGE_PANELS_HEADER = "Yard & Season Menus",
	GARAGE_TOW_CAPABLE = "Tow Ready",
	GARAGE_PALLET_CAPABLE = "Pallet Lift",
	GARAGE_CARGO_ONLY = "Cargo Only",
}

local function tr(key: string): string
	local value = Strings.t(key)
	if value == key and FALLBACK_STRINGS[key] then
		return FALLBACK_STRINGS[key]
	end
	return value
end

export type StatBar = {
	id: string,
	label: string,
	valueText: string,
	fill: number,
	color: Color3,
}

export type BuiltStatBar = {
	id: string,
	label: string,
	value: number,
	maxValue: number,
	ratio: number,
	barSize: UDim2,
	color: Color3,
}

export type DetailOpts = {
	customName: string?,
	partSpeed: number?,
	partMud: number?,
	cargoWeight: number?,
	cargoCapacity: number?,
	conditionPct: number?,
	towSlowdown: number?,
	trailerHitched: boolean?,
	inMud: boolean?,
	errorReason: string?,
}

export type VehicleDetail = {
	status: string, -- "ready" | "empty" | "error"
	title: string,
	headerTitle: string,
	subtitle: string,
	emptyMessage: string?,
	errorMessage: string?,
	vehicleId: string?,
	displayName: string?,
	iconKey: string,
	topSpeed: number?,
	maxCargoWeight: number?,
	cargoSlots: number?,
	offRoadPct: number?,
	canTow: boolean?,
	canLiftPallets: boolean?,
	towRatingText: string?,
	haulCapabilityText: string?,
	conditionPct: number?,
	vehiclePrice: number?,
	stats: { StatBar }?,
}

export type WearSummary = {
	conditionPct: number,
	wear: number,
	isWorn: boolean,
	estimatedBill: number,
	speedFactor: number,
	speedLossPct: number,
	message: string,
}

local MAX_NAME_LEN = 20

export type SeasonMenuTarget = {
	id: string,
	gui: string,
	event: string,
	labelKey: string,
	fallbackLabel: string,
}

local SEASON_MENU_TARGETS: { SeasonMenuTarget } = {
	{
		id = "Skills",
		gui = "SkillsUi",
		event = "ToggleSkills",
		labelKey = "SKILLS_TITLE",
		fallbackLabel = "Skills",
	},
	{
		id = "Crew",
		gui = "CrewUi",
		event = "ToggleCrew",
		labelKey = "CREW_TITLE",
		fallbackLabel = "Yard crew",
	},
	{
		id = "SeasonPass",
		gui = "SeasonPassUi",
		event = "ToggleSeasonPass",
		labelKey = "PASS_TITLE",
		fallbackLabel = "Season pass",
	},
	{
		id = "Quests",
		gui = "QuestUi",
		event = "ToggleQuests",
		labelKey = "QUEST_TITLE",
		fallbackLabel = "Quest journal",
	},
	{
		id = "Legacy",
		gui = "LegacyUi",
		event = "ToggleLegacy",
		labelKey = "LEGACY_TITLE",
		fallbackLabel = "Legacy and Teardown",
	},
}

function GarageInspect.seasonMenuTargets(): { SeasonMenuTarget }
	return SEASON_MENU_TARGETS
end

-- Fires a named BindableEvent inside PlayerGui[guiName] when mounted; returns false safely otherwise.
function GarageInspect.fireToggleEvent(playerGui: any, guiName: string, eventName: string): boolean
	if typeof(playerGui) ~= "table" and typeof(playerGui) ~= "Instance" then
		return false
	end
	if typeof(guiName) ~= "string" or typeof(eventName) ~= "string" then
		return false
	end
	local guiObj = if typeof((playerGui :: any).FindFirstChild) == "function"
		then (playerGui :: any):FindFirstChild(guiName)
		else (playerGui :: any)[guiName]
	if not guiObj then
		return false
	end
	local ev = if typeof(guiObj.FindFirstChild) == "function"
		then guiObj:FindFirstChild(eventName)
		else guiObj[eventName]
	if not ev or typeof(ev.Fire) ~= "function" then
		return false
	end
	local ok = pcall(function()
		ev:Fire()
	end)
	return ok
end

function GarageInspect.sanitizeName(raw: string): string
	local trimmed = string.gsub(raw, "^%s+", "")
	trimmed = string.gsub(trimmed, "%s+$", "")
	trimmed = string.gsub(trimmed, "%c", "")
	if #trimmed > MAX_NAME_LEN then
		trimmed = string.sub(trimmed, 1, MAX_NAME_LEN)
	end
	return trimmed
end

function GarageInspect.iconForVehicle(vehicleId: string?): string
	if typeof(vehicleId) ~= "string" or vehicleId == "" then
		return "Wheel"
	end
	return IconSheet.keyForShopItem(vehicleId, "Vehicle")
end

function GarageInspect.iconForPart(slot: string): string
	return IconSheet.keyForPart(slot)
end

local function loadVehicleWear(): any?
	local ok, mod = pcall(function()
		local Shared = ReplicatedStorage:WaitForChild("Shared")
		local Config = Shared:WaitForChild("Config")
		return require(Config:WaitForChild("VehicleWear"))
	end)
	return if ok and typeof(mod) == "table" then mod else nil
end

function GarageInspect.turntableAngle(
	currentDeg: number,
	dt: number,
	autoSpin: boolean,
	reducedMotion: boolean
): number
	local base = if typeof(currentDeg) == "number" and currentDeg == currentDeg
		then currentDeg
		else 0
	if autoSpin and not reducedMotion and typeof(dt) == "number" and dt == dt and dt > 0 then
		base += GarageInspect.TURNTABLE_SPIN_DPS * dt
	end
	return ((base % 360) + 360) % 360
end

function GarageInspect.turntableDragDelta(dxPx: number, widthPx: number): number
	if typeof(dxPx) ~= "number" or dxPx ~= dxPx or dxPx == math.huge or dxPx == -math.huge then
		return 0
	end
	local safeW = if typeof(widthPx) == "number"
			and widthPx == widthPx
			and widthPx > 120
		then widthPx
		else 300
	return math.clamp((dxPx / safeW) * 240, -180, 180)
end

function GarageInspect.isTurntablePointer(inputType: unknown): boolean
	return inputType == Enum.UserInputType.Touch or inputType == Enum.UserInputType.MouseButton1
end

function GarageInspect.turntableCameraCFrame(
	center: Vector3,
	radius: number,
	yawDeg: number
): CFrame
	local dist = math.max(8, radius * 1.65)
	local rad = math.rad(yawDeg)
	local camPos = center + Vector3.new(math.cos(rad) * dist, dist * 0.36, math.sin(rad) * dist)
	if typeof(CFrame) == "table" or typeof(CFrame) == "userdata" then
		local ok, cf: any = pcall(function()
			return CFrame.lookAt(camPos, center)
		end)
		if ok and cf then
			return cf :: CFrame
		end
	end
	return CFrame.new(camPos)
end

function GarageInspect.wearSummary(conditionPct: number?, vehiclePrice: number?): WearSummary
	local cond = math.clamp(
		if typeof(conditionPct) == "number" and conditionPct == conditionPct
			then conditionPct
			else 100,
		0,
		100
	)
	local wear = math.clamp((100 - cond) / 100, 0, 1)
	local price = if typeof(vehiclePrice) == "number" and vehiclePrice > 0 then vehiclePrice else 0
	local vw = loadVehicleWear()
	local speedFactor = 1
	local bill = 0
	local wornThreshold = 0.6
	if vw then
		if typeof(vw.WORN_AT) == "number" then
			wornThreshold = vw.WORN_AT
		end
		if typeof(vw.speedFactor) == "function" then
			speedFactor = vw.speedFactor(wear)
		end
		if typeof(vw.repairBill) == "function" then
			bill = vw.repairBill(price, wear)
		end
	else
		if wear > wornThreshold then
			local t = (math.min(wear, 1) - wornThreshold) / (1 - wornThreshold)
			speedFactor = 1 - 0.15 * t
		end
		if wear > 0 and price > 0 then
			bill = math.max(25, math.floor(price * 0.03 * math.min(wear, 1)))
		end
	end
	local isWorn = wear >= 0.05
	local speedLossPct = math.max(0, math.floor((1 - speedFactor) * 100 + 0.5))
	local msg = if not isWorn
		then Strings.t("GARAGE_WEAR_HEALTHY")
		elseif bill > 0 then Strings.fmt(
			"GARAGE_WEAR_HINT_FMT",
			math.floor(cond + 0.5),
			UiKit.money(bill)
		)
		else Strings.t("GARAGE_WEAR_WORN")
	return {
		conditionPct = math.floor(cond + 0.5),
		wear = wear,
		isWorn = isWorn,
		estimatedBill = bill,
		speedFactor = speedFactor,
		speedLossPct = speedLossPct,
		message = msg,
	}
end

function GarageInspect.towRatingFor(
	vehicleDef: {
		canTow: boolean?,
		canLiftPallets: boolean?,
		cargoSlots: number?,
	},
	towSlowdown: number?
): (string, string)
	local towText: string
	if vehicleDef.canTow == true then
		if typeof(towSlowdown) == "number" and towSlowdown < 0.45 then
			local dragPct = math.floor(towSlowdown * 100 + 0.5)
			towText = string.format("%s (%d%% drag)", tr("GARAGE_TOW_CAPABLE"), dragPct)
		else
			towText = tr("GARAGE_TOW_CAPABLE")
		end
	elseif vehicleDef.canLiftPallets == true then
		towText = tr("GARAGE_PALLET_CAPABLE")
	else
		towText = tr("GARAGE_CARGO_ONLY")
	end

	local slots = if typeof(vehicleDef.cargoSlots) == "number"
			and vehicleDef.cargoSlots > 0
		then vehicleDef.cargoSlots
		else 0
	local haulText = if slots > 0
		then string.format("%s  \u{00B7}  %d slots", towText, slots)
		else towText
	return towText, haulText
end

-- Clamps a stat value to a normalized [0, 1] ratio, safely returning 0 on <= 0, NaN, or non-positive maxValue.
function GarageInspect.statRatio(value: number, maxValue: number): number
	if
		typeof(value) ~= "number"
		or typeof(maxValue) ~= "number"
		or value ~= value
		or maxValue ~= maxValue
		or maxValue <= 0
		or value <= 0
	then
		return 0
	end
	if value >= maxValue then
		return 1
	end
	local ratio = value / maxValue
	if ratio ~= ratio then
		return 0
	end
	return math.clamp(ratio, 0, 1)
end

-- Maps a normalized stat ratio to semantic, colorblind-safe palette colors (high -> low).
function GarageInspect.statBarColor(ratio: number, colorblindSafe: boolean?): Color3
	local r = if typeof(ratio) == "number" and ratio == ratio then math.clamp(ratio, 0, 1) else 0
	local pal = UiKit.activePalette(colorblindSafe)
	if r >= 0.75 then
		return pal.SUCCESS_TEXT
	elseif r >= 0.5 then
		return pal.INFO_TEXT
	elseif r >= 0.25 then
		return pal.WARN_TEXT
	end
	return pal.ERROR
end

-- WCAG AA (>= 4.5:1) foreground token for ConditionHintCard text & wear indicator borders on dark P.CARD/P.ROW surfaces.
function GarageInspect.wearAccentColor(conditionPct: number?, colorblindSafe: boolean?): Color3
	local cond = math.clamp(
		if typeof(conditionPct) == "number" and conditionPct == conditionPct
			then conditionPct
			else 100,
		0,
		100
	)
	local pal = UiKit.activePalette(colorblindSafe)
	if cond >= 75 then
		return pal.SUCCESS_TEXT
	elseif cond >= 40 then
		return pal.WARN_TEXT
	end
	return pal.ERROR
end

local function extractStatValues(
	statsOrDetail: any
): (number, number, number, number, number, number)
	local speedMax = GarageInspect.STAT_MAX.speed
	local haulMax = GarageInspect.STAT_MAX.haul
	local toughnessMax = GarageInspect.STAT_MAX.toughness

	if typeof(statsOrDetail) ~= "table" then
		return 0, speedMax, 0, haulMax, 0, toughnessMax
	end

	local s = statsOrDetail :: { [any]: any }
	if typeof(s.maxSpeed) == "number" and s.maxSpeed == s.maxSpeed and s.maxSpeed > 0 then
		speedMax = s.maxSpeed
	end
	if typeof(s.maxHaul) == "number" and s.maxHaul == s.maxHaul and s.maxHaul > 0 then
		haulMax = s.maxHaul
	end
	if
		typeof(s.maxToughness) == "number"
		and s.maxToughness == s.maxToughness
		and s.maxToughness > 0
	then
		toughnessMax = s.maxToughness
	end

	local speedVal: number? = if typeof(s.speed) == "number"
		then s.speed
		elseif typeof(s.topSpeed) == "number" then s.topSpeed
		else nil
	local haulVal: number? = if typeof(s.haul) == "number"
		then s.haul
		elseif typeof(s.capacity) == "number" then s.capacity
		elseif typeof(s.maxCargoWeight) == "number" then s.maxCargoWeight
		else nil
	local toughnessVal: number? = if typeof(s.toughness) == "number"
		then s.toughness
		elseif typeof(s.offRoadPct) == "number" then s.offRoadPct
		elseif typeof(s.offRoad) == "number" then s.offRoad * 100
		elseif typeof(s.conditionPct) == "number" then s.conditionPct
		elseif typeof(s.condition) == "number" then s.condition
		else nil

	-- Also accept an array of StatBar entries (e.g. output of GarageInspect.statsFor).
	if speedVal == nil and haulVal == nil and toughnessVal == nil then
		for _, entry in pairs(s) do
			if typeof(entry) == "table" and typeof(entry.id) == "string" then
				local fillNum = if typeof(entry.fill) == "number" then entry.fill else 0
				local parsed = if typeof(entry.valueText) == "string"
					then tonumber(string.match(entry.valueText, "^([%-%d%.]+)"))
					else nil
				if entry.id == "speed" then
					speedVal = parsed or (fillNum * speedMax)
				elseif entry.id == "capacity" or entry.id == "haul" then
					haulVal = parsed or (fillNum * haulMax)
				elseif entry.id == "offroad" or entry.id == "toughness" then
					toughnessVal = parsed or (fillNum * toughnessMax)
				end
			end
		end
	end

	local safeSpeed = if typeof(speedVal) == "number" and speedVal == speedVal then speedVal else 0
	local safeHaul = if typeof(haulVal) == "number" and haulVal == haulVal then haulVal else 0
	local safeTough = if typeof(toughnessVal) == "number" and toughnessVal == toughnessVal
		then toughnessVal
		else 0

	return safeSpeed, speedMax, safeHaul, haulMax, safeTough, toughnessMax
end

-- Builds normalized, colorblind-safe stat bar descriptors for Speed, Haul, and Toughness.
function GarageInspect.buildStatBars(statsOrDetail: any, colorblindSafe: boolean?): { BuiltStatBar }
	local speedVal, speedMax, haulVal, haulMax, toughVal, toughMax =
		extractStatValues(statsOrDetail)

	local specs = {
		{ id = "speed", label = "Speed", value = speedVal, maxValue = speedMax },
		{ id = "haul", label = "Haul", value = haulVal, maxValue = haulMax },
		{ id = "toughness", label = "Toughness", value = toughVal, maxValue = toughMax },
	}

	local bars: { BuiltStatBar } = {}
	for _, spec in specs do
		local ratio = GarageInspect.statRatio(spec.value, spec.maxValue)
		table.insert(bars, {
			id = spec.id,
			label = spec.label,
			value = spec.value,
			maxValue = spec.maxValue,
			ratio = ratio,
			barSize = UDim2.fromScale(ratio, 1),
			color = GarageInspect.statBarColor(ratio, colorblindSafe),
		})
	end
	return bars
end

function GarageInspect.statsFor(
	vehicleDef: {
		topSpeed: number,
		maxCargoWeight: number,
		offRoad: number,
		canTow: boolean,
	},
	partSpeed: number?,
	partMud: number?,
	cargoCapacity: number?,
	conditionPct: number?,
	colorblindSafe: boolean?
): { StatBar }
	local speedMult = if typeof(partSpeed) == "number" and partSpeed > 0 then partSpeed else 1
	local mudBonus = if typeof(partMud) == "number" and partMud > 0 then partMud else 0
	local effSpeed = math.floor(vehicleDef.topSpeed * speedMult + 0.5)
	local effCap = if typeof(cargoCapacity) == "number" and cargoCapacity > 0
		then cargoCapacity
		else vehicleDef.maxCargoWeight
	local effOffRoad = math.clamp(vehicleDef.offRoad + mudBonus, 0, 1)
	local cond = math.clamp(if typeof(conditionPct) == "number" then conditionPct else 100, 0, 100)

	local speedRatio = GarageInspect.statRatio(effSpeed, GarageInspect.STAT_MAX.speed)
	local capRatio = GarageInspect.statRatio(effCap, GarageInspect.STAT_MAX.haul)
	local offRoadRatio = GarageInspect.statRatio(effOffRoad * 100, GarageInspect.STAT_MAX.toughness)
	local condRatio = GarageInspect.statRatio(cond, 100)

	return {
		{
			id = "speed",
			label = tr("GARAGE_STAT_SPEED"),
			valueText = string.format("%d studs/s", effSpeed),
			fill = speedRatio,
			color = GarageInspect.statBarColor(speedRatio, colorblindSafe),
		},
		{
			id = "capacity",
			label = tr("GARAGE_STAT_CAPACITY"),
			valueText = string.format("%d lbs", effCap),
			fill = capRatio,
			color = GarageInspect.statBarColor(capRatio, colorblindSafe),
		},
		{
			id = "offroad",
			label = tr("GARAGE_STAT_OFFROAD"),
			valueText = string.format("%d%%", math.floor(effOffRoad * 100 + 0.5)),
			fill = offRoadRatio,
			color = GarageInspect.statBarColor(offRoadRatio, colorblindSafe),
		},
		{
			id = "condition",
			label = tr("GARAGE_STAT_CONDITION"),
			valueText = string.format("%d%%", math.floor(cond + 0.5)),
			fill = condRatio,
			color = GarageInspect.statBarColor(condRatio, colorblindSafe),
		},
	}
end

function GarageInspect.buildDetail(
	vehiclesConfig: any,
	vehicleId: string?,
	opts: DetailOpts?
): VehicleDetail
	local hasForcedError = opts ~= nil
		and typeof(opts.errorReason) == "string"
		and opts.errorReason ~= ""
	if hasForcedError or typeof(vehiclesConfig) ~= "table" then
		return {
			status = "error",
			title = tr("GARAGE_ERROR_TITLE"),
			headerTitle = tr("GARAGE_TITLE"),
			subtitle = tr("GARAGE_ERROR_MSG"),
			errorMessage = tr("GARAGE_ERROR_MSG"),
			iconKey = "Bolts",
		}
	end

	if typeof(vehicleId) ~= "string" or vehicleId == "" then
		return {
			status = "empty",
			title = tr("GARAGE_EMPTY_TITLE"),
			headerTitle = tr("GARAGE_TITLE"),
			subtitle = tr("GARAGE_EMPTY_BODY"),
			emptyMessage = tr("GARAGE_EMPTY_BODY"),
			iconKey = "Wheel",
		}
	end

	local vehicleDef = vehiclesConfig[vehicleId]
	if
		typeof(vehicleDef) ~= "table"
		or typeof(vehicleDef.topSpeed) ~= "number"
		or typeof(vehicleDef.maxCargoWeight) ~= "number"
		or typeof(vehicleDef.offRoad) ~= "number"
	then
		return {
			status = "error",
			title = tr("GARAGE_ERROR_TITLE"),
			headerTitle = tr("GARAGE_TITLE"),
			subtitle = tr("GARAGE_ERROR_MSG"),
			errorMessage = tr("GARAGE_ERROR_MSG"),
			vehicleId = vehicleId,
			iconKey = "Bolts",
		}
	end

	local o = opts or ({} :: DetailOpts)
	local speedMult = if typeof(o.partSpeed) == "number" and o.partSpeed > 0 then o.partSpeed else 1
	local mudBonus = if typeof(o.partMud) == "number" and o.partMud > 0 then o.partMud else 0
	local effSpeed = math.floor(vehicleDef.topSpeed * speedMult + 0.5)
	local effCap = if typeof(o.cargoCapacity) == "number" and o.cargoCapacity > 0
		then o.cargoCapacity
		else vehicleDef.maxCargoWeight
	local loadWeight = if typeof(o.cargoWeight) == "number" and o.cargoWeight >= 0
		then o.cargoWeight
		else 0
	local effOffRoadPct = math.floor(math.clamp(vehicleDef.offRoad + mudBonus, 0, 1) * 100 + 0.5)
	local cond =
		math.clamp(if typeof(o.conditionPct) == "number" then o.conditionPct else 100, 0, 100)
	local slots = if typeof(vehicleDef.cargoSlots) == "number" then vehicleDef.cargoSlots else 0
	local towText, haulText = GarageInspect.towRatingFor(vehicleDef, o.towSlowdown)

	local displayName = if typeof(vehicleDef.displayName) == "string"
			and vehicleDef.displayName ~= ""
		then vehicleDef.displayName
		else vehicleId
	local customName = if typeof(o.customName) == "string" and o.customName ~= ""
		then o.customName
		else nil
	local activeName = customName or displayName

	local flags = {}
	table.insert(flags, string.format(tr("GARAGE_BED_FMT"), loadWeight, effCap, slots))
	table.insert(flags, towText)
	if o.trailerHitched then
		table.insert(flags, tr("GARAGE_TRAILER_HITCHED"))
	end
	if o.inMud then
		table.insert(flags, tr("GARAGE_IN_MUD"))
	end

	return {
		status = "ready",
		title = string.format(
			"%s (%s)  \u{00B7}  Condition: %d%%",
			activeName,
			displayName,
			math.floor(cond + 0.5)
		),
		headerTitle = Strings.fmt("GARAGE_TITLE_FMT", activeName),
		subtitle = table.concat(flags, "  \u{00B7}  "),
		vehicleId = vehicleId,
		displayName = displayName,
		iconKey = GarageInspect.iconForVehicle(vehicleId),
		topSpeed = effSpeed,
		maxCargoWeight = effCap,
		cargoSlots = slots,
		offRoadPct = effOffRoadPct,
		canTow = vehicleDef.canTow == true,
		canLiftPallets = vehicleDef.canLiftPallets == true,
		towRatingText = towText,
		haulCapabilityText = haulText,
		conditionPct = cond,
		vehiclePrice = if typeof(vehicleDef.price) == "number" then vehicleDef.price else 0,
		stats = GarageInspect.statsFor(vehicleDef, o.partSpeed, o.partMud, effCap, cond),
	}
end

function GarageInspect.findOwnedTruck(userId: number): Model?
	for _, child in Workspace:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("OwnerUserId") == userId then
			local vType = child:GetAttribute("VehicleType")
			if typeof(vType) == "string" and vType ~= "UtilityTrailer" then
				return child
			end
		end
	end
	return nil
end

local function partSummary(part: {
	speedMult: number?,
	mudBonus: number?,
	cargoSlowdown: number?,
	towSlowdown: number?,
}): string
	if part.speedMult then
		return string.format("+%d%% speed", math.floor((part.speedMult - 1) * 100 + 0.5))
	elseif part.mudBonus then
		return string.format("+%.1f mud", part.mudBonus)
	elseif part.cargoSlowdown then
		return string.format("%d%% cargo drag", math.floor(part.cargoSlowdown * 100 + 0.5))
	elseif part.towSlowdown then
		return string.format("%d%% tow drag", math.floor(part.towSlowdown * 100 + 0.5))
	end
	return tr("GARAGE_STOCK_PART")
end

local function makeText(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	font: Enum.Font,
	color: Color3,
	alignX: Enum.TextXAlignment,
	minSize: number,
	maxSize: number
): TextLabel
	local lbl = Instance.new("TextLabel")
	lbl.Size = size
	lbl.Position = pos
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = alignX
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Font = font
	lbl.TextColor3 = color
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	local floor = math.max(UiKit.MIN_BODY_TEXT, minSize)
	local scaledMax = math.max(floor, UiKit.fontSize(maxSize))
	limit.MaxTextSize = scaledMax
	limit.MinTextSize = floor
	limit.Parent = lbl
	return lbl
end

local function makeSectionHeader(parent: Instance, order: number, text: string)
	local pal = UiKit.PALETTE
	local headerH = math.max(24, UiKit.fontSize(16) + 6)
	local lbl = makeText(
		parent,
		string.upper(text),
		UDim2.new(1, -8, 0, headerH),
		UDim2.new(),
		F.BOLD,
		pal.GOLD,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		14
	)
	lbl.LayoutOrder = order
end

local function makeActionButton(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	pos: UDim2,
	bgColor: Color3,
	textColor: Color3,
	maxTextSize: number
): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = size
	btn.Position = pos
	btn.BackgroundColor3 = bgColor
	btn.Font = F.BOLD
	btn.TextColor3 = textColor
	btn.TextScaled = true
	btn.TextWrapped = true
	btn.TextTruncate = Enum.TextTruncate.AtEnd
	btn.Text = text
	btn.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = btn
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 3)
	pad.PaddingRight = UDim.new(0, 3)
	pad.Parent = btn
	local limit = Instance.new("UITextSizeConstraint")
	local scaledBtnMax = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(maxTextSize))
	limit.MaxTextSize = scaledBtnMax
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = btn
	UiKit.wireFeedback(btn, "click")
	return btn
end

local function pickFirstButton(panel: Frame, closeButton: TextButton): GuiObject?
	for _, d in panel:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and d ~= closeButton then
			return d
		end
	end
	return closeButton
end

local function loadConfigs(): (boolean, any, any, any, any)
	local ok, Vehicles, Parts, PaintConfig, VehicleSkins = pcall(function()
		local Shared = ReplicatedStorage:WaitForChild("Shared")
		local Config = Shared:WaitForChild("Config")
		return require(Config:WaitForChild("Vehicles")),
			require(Config:WaitForChild("Parts")),
			require(Config:WaitForChild("Paint")),
			require(Config:WaitForChild("VehicleSkins"))
	end)
	if
		not ok
		or typeof(Vehicles) ~= "table"
		or typeof(Parts) ~= "table"
		or typeof(PaintConfig) ~= "table"
	then
		return false, nil, nil, nil, nil
	end
	return true, Vehicles, Parts, PaintConfig, VehicleSkins
end

local function renderStateCard(
	body: ScrollingFrame,
	titleText: string,
	messageText: string,
	iconKey: string,
	accentColor: Color3,
	buttonName: string,
	buttonText: string,
	buttonColor: Color3,
	onAction: () -> ()
)
	local pal = UiKit.PALETTE
	local scale = UiKit.textScale()
	local titleH = math.max(24, UiKit.fontSize(16) + 6)
	local msgY = 12 + titleH + 4
	local msgH = math.max(38, math.ceil(44 * scale))
	local btnY = math.max(84, msgY + msgH + 8)
	local card = Instance.new("Frame")
	card.Name = "StateCard"
	card.LayoutOrder = 10
	card.Size = UDim2.new(1, -8, 0, btnY + GarageInspect.MIN_TOUCH_TARGET + 12)
	card.BackgroundColor3 = pal.CARD
	card.Parent = body
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = accentColor
	stroke.Transparency = 0.25
	stroke.Parent = card

	IconSheet.createIconBadge(card, iconKey, 44, UDim2.fromOffset(12, 12), accentColor, false)

	local titleLbl = makeText(
		card,
		titleText,
		UDim2.new(1, -76, 0, titleH),
		UDim2.fromOffset(66, 12),
		F.BOLD,
		accentColor,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		16
	)
	titleLbl.TextWrapped = true

	local msg = makeText(
		card,
		messageText,
		UDim2.new(1, -76, 0, msgH),
		UDim2.fromOffset(66, msgY),
		F.REGULAR,
		pal.TEXT,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		14
	)
	msg.TextWrapped = true

	local actionBtn = makeActionButton(
		card,
		buttonName,
		buttonText,
		UDim2.new(1, -24, 0, GarageInspect.MIN_TOUCH_TARGET),
		UDim2.fromOffset(12, btnY),
		buttonColor,
		pal.TEXT,
		15
	)
	actionBtn.Activated:Connect(onAction)
end

local function renderStatusCard(body: ScrollingFrame, detail: VehicleDetail, compact: boolean)
	local pal = UiKit.PALETTE
	local statusCard = Instance.new("Frame")
	statusCard.Name = "VehicleDetailCard"
	statusCard.LayoutOrder = 10
	statusCard.Size = UDim2.new(1, -8, 0, if compact then 78 else 64)
	statusCard.AutomaticSize = Enum.AutomaticSize.Y
	statusCard.BackgroundColor3 = pal.CARD
	statusCard.Parent = body
	local scCorner = Instance.new("UICorner")
	scCorner.CornerRadius = UDim.new(0, 8)
	scCorner.Parent = statusCard
	local scPad = Instance.new("UIPadding")
	scPad.PaddingBottom = UDim.new(0, 8)
	scPad.Parent = statusCard

	IconSheet.createIconBadge(
		statusCard,
		detail.iconKey,
		44,
		UDim2.fromOffset(8, 10),
		pal.GOLD,
		false
	)

	local textCol = Instance.new("Frame")
	textCol.Name = "TextColumn"
	textCol.Position = UDim2.fromOffset(60, 8)
	textCol.Size = UDim2.new(1, -68, 0, 0)
	textCol.AutomaticSize = Enum.AutomaticSize.Y
	textCol.BackgroundTransparency = 1
	textCol.Parent = statusCard
	local textLayout = Instance.new("UIListLayout")
	textLayout.Padding = UDim.new(0, 3)
	textLayout.SortOrder = Enum.SortOrder.LayoutOrder
	textLayout.Parent = textCol

	local titleLbl = Instance.new("TextLabel")
	titleLbl.LayoutOrder = 1
	titleLbl.Size = UDim2.new(1, 0, 0, math.max(22, UiKit.fontSize(15) + 4))
	titleLbl.AutomaticSize = Enum.AutomaticSize.Y
	titleLbl.BackgroundTransparency = 1
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextWrapped = true
	titleLbl.Font = F.BOLD
	titleLbl.TextColor3 = pal.TEXT
	titleLbl.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
	titleLbl.Text = detail.title
	titleLbl.Parent = textCol

	local sub = Instance.new("TextLabel")
	sub.LayoutOrder = 2
	sub.Size = UDim2.new(1, 0, 0, math.max(20, UiKit.fontSize(14) + 4))
	sub.AutomaticSize = Enum.AutomaticSize.Y
	sub.BackgroundTransparency = 1
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextWrapped = true
	sub.Font = F.REGULAR
	sub.TextColor3 = pal.MUTED
	sub.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
	sub.Text = detail.subtitle
	sub.Parent = textCol
end

local turntableStateByPanel: { [Instance]: { yawDeg: number, autoSpin: boolean } } = setmetatable(
	{},
	{ __mode = "k" }
) :: any

local function cloneTruckPreview(worldModel: WorldModel, truck: Model?): (Vector3, number, number)
	if not truck then
		return Vector3.new(), 10, 0
	end
	local partCount = 0
	local ok, clone = pcall(function()
		return truck:Clone()
	end)
	if ok and clone and clone:IsA("Model") then
		for _, desc in clone:GetDescendants() do
			if
				desc:IsA("LuaSourceContainer")
				or desc:IsA("Constraint")
				or desc:IsA("JointInstance")
			then
				desc:Destroy()
			elseif desc:IsA("BasePart") then
				desc.Anchored = true
				desc.CanCollide = false
				partCount += 1
			end
		end
		if partCount > 0 then
			clone:PivotTo(CFrame.new())
			clone.Parent = worldModel
			local _, boundsSize = clone:GetBoundingBox()
			local radius = math.max(8, boundsSize.Magnitude * 0.55)
			return Vector3.new(0, boundsSize.Y * 0.15, 0), radius, partCount
		end
		clone:Destroy()
	end
	return Vector3.new(), 10, 0
end

local function renderTurntableSection(
	body: ScrollingFrame,
	detail: VehicleDetail,
	truck: Model?,
	panel: Frame,
	compact: boolean
)
	makeSectionHeader(body, 14, Strings.t("GARAGE_PREVIEW_HEADER"))
	local state = turntableStateByPanel[panel]
	if not state then
		state = { yawDeg = 35, autoSpin = true }
		turntableStateByPanel[panel] = state
	end

	local pal = UiKit.PALETTE
	local btnH = math.max(GarageInspect.MIN_TOUCH_TARGET, UiKit.fontSize(20) + 16)
	local cardHeight = (if compact then 142 else 156) + (btnH - GarageInspect.MIN_TOUCH_TARGET)
	local card = Instance.new("Frame")
	card.Name = "TurntableCard"
	card.LayoutOrder = 16
	card.Size = UDim2.new(1, -8, 0, cardHeight)
	card.BackgroundColor3 = pal.CARD
	card.Parent = body
	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 8)
	cardCorner.Parent = card
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Thickness = 1.5
	cardStroke.Color = pal.GOLD
	cardStroke.Transparency = 0.4
	cardStroke.Parent = card

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "TurntableViewport"
	viewport.Active = true
	viewport.Position = UDim2.fromOffset(8, 6)
	viewport.Size = UDim2.new(1, -16, 1, -(btnH + 14))
	viewport.BackgroundColor3 = Color3.fromRGB(22, 26, 36)
	pcall(function()
		viewport.Ambient = Color3.fromRGB(165, 175, 195)
		viewport.LightColor = Color3.fromRGB(255, 245, 230)
		viewport.LightDirection = Vector3.new(-1, -2, -1)
	end)
	viewport.Parent = card
	local vpCorner = Instance.new("UICorner")
	vpCorner.CornerRadius = UDim.new(0, 8)
	vpCorner.Parent = viewport

	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local cam = Instance.new("Camera")
	pcall(function()
		cam.FieldOfView = 42
	end)
	cam.Parent = viewport
	pcall(function()
		viewport.CurrentCamera = cam
	end)

	local center, radius, clonedParts = cloneTruckPreview(world, truck)
	pcall(function()
		cam.CFrame = GarageInspect.turntableCameraCFrame(center, radius, state.yawDeg)
	end)

	if clonedParts == 0 then
		IconSheet.createIconBadge(
			viewport,
			detail.iconKey,
			48,
			UDim2.new(0.5, -24, 0.5, -24),
			pal.GOLD,
			false
		)
	end

	local angleLbl = makeText(
		viewport,
		string.format("%d\u{00B0}", math.floor(state.yawDeg + 0.5)),
		UDim2.fromOffset(math.max(60, UiKit.fontSize(48)), math.max(22, UiKit.fontSize(14) + 8)),
		UDim2.new(1, -6, 1, -4),
		F.BOLD,
		pal.MUTED,
		Enum.TextXAlignment.Right,
		UiKit.MIN_BODY_TEXT,
		14
	)
	angleLbl.AnchorPoint = Vector2.new(1, 1)

	local function syncTurntable()
		angleLbl.Text = string.format("%d\u{00B0}", math.floor(state.yawDeg + 0.5))
		pcall(function()
			cam.CFrame = GarageInspect.turntableCameraCFrame(center, radius, state.yawDeg)
		end)
	end

	local btnRow = Instance.new("Frame")
	btnRow.BackgroundTransparency = 1
	btnRow.Position = UDim2.new(0, 8, 1, -(btnH + 4))
	btnRow.Size = UDim2.new(1, -16, 0, btnH)
	btnRow.Parent = card
	local btnLayout = Instance.new("UIListLayout")
	btnLayout.FillDirection = Enum.FillDirection.Horizontal
	btnLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	btnLayout.Padding = UDim.new(0, 8)
	btnLayout.Parent = btnRow

	local btnW = if compact then 88 else 112
	local leftBtn = makeActionButton(
		btnRow,
		"TurnLeftBtn",
		Strings.t("GARAGE_TURN_LEFT"),
		UDim2.fromOffset(btnW, btnH),
		UDim2.new(),
		pal.ROW_ACTIVE,
		pal.TEXT,
		14
	)
	local spinBtn = makeActionButton(
		btnRow,
		"TurnAutoBtn",
		Strings.t(if state.autoSpin then "GARAGE_TURN_AUTO" else "GARAGE_TURN_PAUSED"),
		UDim2.fromOffset(btnW, btnH),
		UDim2.new(),
		if state.autoSpin then pal.GOLD else pal.ROW,
		if state.autoSpin then pal.ON_GOLD else pal.TEXT,
		14
	)
	local rightBtn = makeActionButton(
		btnRow,
		"TurnRightBtn",
		Strings.t("GARAGE_TURN_RIGHT"),
		UDim2.fromOffset(btnW, btnH),
		UDim2.new(),
		pal.ROW_ACTIVE,
		pal.TEXT,
		14
	)

	leftBtn.Activated:Connect(function()
		state.yawDeg = GarageInspect.turntableAngle(
			state.yawDeg - GarageInspect.TURNTABLE_STEP_DEG,
			0,
			false,
			false
		)
		syncTurntable()
	end)
	rightBtn.Activated:Connect(function()
		state.yawDeg = GarageInspect.turntableAngle(
			state.yawDeg + GarageInspect.TURNTABLE_STEP_DEG,
			0,
			false,
			false
		)
		syncTurntable()
	end)
	spinBtn.Activated:Connect(function()
		local livePal = UiKit.PALETTE
		state.autoSpin = not state.autoSpin
		spinBtn.Text =
			Strings.t(if state.autoSpin then "GARAGE_TURN_AUTO" else "GARAGE_TURN_PAUSED")
		spinBtn.BackgroundColor3 = if state.autoSpin then livePal.GOLD else livePal.ROW
		spinBtn.TextColor3 = if state.autoSpin then livePal.ON_GOLD else livePal.TEXT
	end)

	local dragging = false
	local dragInput: InputObject? = nil
	local lastX = 0
	local dragChangedConn: RBXScriptConnection? = nil
	local dragEndedConn: RBXScriptConnection? = nil
	pcall(function()
		viewport.InputBegan:Connect(function(input: InputObject)
			if GarageInspect.isTurntablePointer(input.UserInputType) then
				dragging = true
				dragInput = input
				lastX = input.Position.X
			end
		end)
		dragChangedConn = UserInputService.InputChanged:Connect(function(input: InputObject)
			if not dragging or not panel.Visible then
				return
			end
			if input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement then
				local dx = input.Position.X - lastX
				lastX = input.Position.X
				if dx ~= 0 then
					local vpWidth = if viewport.AbsoluteSize then viewport.AbsoluteSize.X else 320
					local deltaDeg = GarageInspect.turntableDragDelta(dx, vpWidth)
					state.yawDeg =
						GarageInspect.turntableAngle(state.yawDeg + deltaDeg, 0, false, false)
					syncTurntable()
				end
			end
		end)
		dragEndedConn = UserInputService.InputEnded:Connect(function(input: InputObject)
			if input == dragInput or GarageInspect.isTurntablePointer(input.UserInputType) then
				dragging = false
				dragInput = nil
			end
		end)
	end)

	if clonedParts > 0 and RunService and RunService.RenderStepped then
		local spinConn: RBXScriptConnection? = nil
		spinConn = RunService.RenderStepped:Connect(function(dt: number)
			if not card.Parent or not panel.Visible then
				if not card.Parent and spinConn then
					spinConn:Disconnect()
					spinConn = nil
				end
				return
			end
			if state.autoSpin and not Motion.isReduced(Players.LocalPlayer) then
				state.yawDeg = GarageInspect.turntableAngle(state.yawDeg, dt, true, false)
				syncTurntable()
			end
		end)
		if (card :: any).Destroying then
			card.Destroying:Connect(function()
				if spinConn then
					spinConn:Disconnect()
					spinConn = nil
				end
				if dragChangedConn then
					dragChangedConn:Disconnect()
					dragChangedConn = nil
				end
				if dragEndedConn then
					dragEndedConn:Disconnect()
					dragEndedConn = nil
				end
			end)
		end
	elseif (card :: any).Destroying then
		card.Destroying:Connect(function()
			if dragChangedConn then
				dragChangedConn:Disconnect()
				dragChangedConn = nil
			end
			if dragEndedConn then
				dragEndedConn:Disconnect()
				dragEndedConn = nil
			end
		end)
	end
end

local priorRatiosByBody: { [Instance]: { [string]: number } } = setmetatable({}, { __mode = "k" }) :: any

local function renderStatsSection(body: ScrollingFrame, detail: VehicleDetail, compact: boolean)
	makeSectionHeader(body, 20, tr("GARAGE_STATS_HEADER"))
	local stats: { StatBar } = if detail.stats then detail.stats else {} :: { StatBar }
	local pal = UiKit.activePalette()
	local priorRatios = priorRatiosByBody[body]
	if not priorRatios then
		priorRatios = {}
		priorRatiosByBody[body] = priorRatios
	end
	local barCount = #stats
	local rowH = math.max(28, UiKit.fontSize(14) + 10)
	local textH = math.max(22, UiKit.fontSize(14) + 4)
	local statsContainer = Instance.new("Frame")
	statsContainer.Name = "StatsCard"
	statsContainer.LayoutOrder = 25
	statsContainer.Size = UDim2.new(1, -8, 0, 14 + (barCount + 1) * rowH)
	statsContainer.BackgroundColor3 = pal.CARD
	statsContainer.Parent = body
	local stcCorner = Instance.new("UICorner")
	stcCorner.CornerRadius = UDim.new(0, 8)
	stcCorner.Parent = statsContainer

	local labelWidth = if compact then 102 else 116
	local trackLeft = if compact then 114 else 128
	local trackReduce = if compact then 208 else 230
	local valWidth = if compact then 82 else 90

	for i, bar in stats do
		local y = 8 + (i - 1) * rowH
		makeText(
			statsContainer,
			bar.label,
			UDim2.fromOffset(labelWidth, textH),
			UDim2.fromOffset(10, y),
			F.BODY,
			pal.TEXT,
			Enum.TextXAlignment.Left,
			UiKit.MIN_BODY_TEXT,
			14
		)

		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(trackLeft, y + math.floor((textH - 10) / 2))
		track.Size = UDim2.new(1, -trackReduce, 0, 10)
		track.BackgroundColor3 = pal.TRACK
		track.ClipsDescendants = true
		track.Parent = statsContainer
		local trCorner = Instance.new("UICorner")
		trCorner.CornerRadius = UDim.new(1, 0)
		trCorner.Parent = track

		local ratio = GarageInspect.statRatio(bar.fill, 1)
		local barColor = GarageInspect.statBarColor(ratio)
		local startRatio = if priorRatios[bar.id] ~= nil then priorRatios[bar.id] else 0
		priorRatios[bar.id] = ratio

		local fill = Instance.new("Frame")
		fill.Name = "Fill_" .. bar.id
		fill.BorderSizePixel = 0
		fill.Size = UDim2.fromScale(startRatio, 1)
		fill.BackgroundColor3 = barColor
		fill.Parent = track
		local flCorner = Instance.new("UICorner")
		flCorner.CornerRadius = UDim.new(1, 0)
		flCorner.Parent = fill

		Motion.tween(
			fill,
			TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(ratio, 1), BackgroundColor3 = barColor }
		)

		local valLbl = makeText(
			statsContainer,
			bar.valueText,
			UDim2.fromOffset(valWidth, textH),
			UDim2.new(1, -10, 0, y),
			F.BOLD,
			pal.GOLD,
			Enum.TextXAlignment.Right,
			UiKit.MIN_BODY_TEXT,
			14
		)
		valLbl.AnchorPoint = Vector2.new(1, 0)
	end

	local towY = 8 + barCount * rowH
	makeText(
		statsContainer,
		tr("GARAGE_STAT_TOW"),
		UDim2.fromOffset(labelWidth, textH),
		UDim2.fromOffset(10, towY),
		F.BODY,
		pal.TEXT,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		14
	)
	local towVal = makeText(
		statsContainer,
		detail.haulCapabilityText or tr("GARAGE_CARGO_ONLY"),
		UDim2.new(1, -(labelWidth + 24), 0, textH),
		UDim2.new(1, -10, 0, towY),
		F.BOLD,
		if detail.canTow then pal.SUCCESS_TEXT else pal.MUTED,
		Enum.TextXAlignment.Right,
		UiKit.MIN_BODY_TEXT,
		14
	)
	towVal.AnchorPoint = Vector2.new(1, 0)

	local wear = GarageInspect.wearSummary(detail.conditionPct, detail.vehiclePrice)
	local wearColor = GarageInspect.wearAccentColor(wear.conditionPct)
	local wearCard = Instance.new("Frame")
	wearCard.Name = "ConditionHintCard"
	wearCard.LayoutOrder = 26
	wearCard.Size = UDim2.new(1, -8, 0, math.max(36, UiKit.fontSize(14) + 20))
	wearCard.AutomaticSize = Enum.AutomaticSize.Y
	wearCard.BackgroundColor3 = pal.ROW
	wearCard.Parent = body
	local wcCorner = Instance.new("UICorner")
	wcCorner.CornerRadius = UDim.new(0, 8)
	wcCorner.Parent = wearCard
	local wcStroke = Instance.new("UIStroke")
	wcStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	wcStroke.Color = wearColor
	wcStroke.Thickness = 1
	wcStroke.Transparency = 0.35
	wcStroke.Parent = wearCard
	local wcPad = Instance.new("UIPadding")
	wcPad.PaddingTop = UDim.new(0, 8)
	wcPad.PaddingBottom = UDim.new(0, 8)
	wcPad.PaddingLeft = UDim.new(0, 10)
	wcPad.PaddingRight = UDim.new(0, 10)
	wcPad.Parent = wearCard
	local wearLbl = Instance.new("TextLabel")
	wearLbl.Name = "ConditionHintLabel"
	wearLbl.Size = UDim2.new(1, 0, 0, math.max(20, UiKit.fontSize(14) + 4))
	wearLbl.AutomaticSize = Enum.AutomaticSize.Y
	wearLbl.BackgroundTransparency = 1
	wearLbl.TextXAlignment = Enum.TextXAlignment.Left
	wearLbl.TextYAlignment = Enum.TextYAlignment.Center
	wearLbl.TextWrapped = true
	wearLbl.Font = F.BODY
	wearLbl.TextColor3 = wearColor
	wearLbl.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
	wearLbl.Text = wear.message
	wearLbl.Parent = wearCard
end

local function renderPartSlotsSection(
	body: ScrollingFrame,
	Parts: any,
	fittedBySlot: { [string]: string }
)
	local pal = UiKit.PALETTE
	makeSectionHeader(body, 30, tr("GARAGE_SLOTS_HEADER"))
	local slotLineH = math.max(20, UiKit.fontSize(14) + 4)
	local slotRowH = math.max(48, slotLineH * 2 + 10)
	local pillW = math.max(96, UiKit.fontSize(72))
	local pillH = math.max(26, UiKit.fontSize(14) + 8)
	for idx, slot in Parts.SLOTS do
		local partId = fittedBySlot[slot]
		local part = if typeof(partId) == "string" then Parts.byId(partId) else nil
		if not part then
			part = Parts.stockFor(slot)
		end
		local slotRow = Instance.new("Frame")
		slotRow.LayoutOrder = 30 + idx
		slotRow.Size = UDim2.new(1, -8, 0, slotRowH)
		slotRow.BackgroundColor3 = pal.ROW
		slotRow.Parent = body
		local srCorner = Instance.new("UICorner")
		srCorner.CornerRadius = UDim.new(0, 8)
		srCorner.Parent = slotRow

		IconSheet.createIconBadge(
			slotRow,
			GarageInspect.iconForPart(slot),
			36,
			UDim2.fromOffset(8, math.floor((slotRowH - 36) / 2)),
			if part.price > 0 then pal.GREEN else pal.MUTED,
			false
		)
		makeText(
			slotRow,
			string.format("%s: %s", Parts.SLOT_NAMES[slot] or slot, part.name),
			UDim2.new(1, -(pillW + 62), 0, slotLineH),
			UDim2.fromOffset(52, 4),
			F.BOLD,
			pal.TEXT,
			Enum.TextXAlignment.Left,
			UiKit.MIN_BODY_TEXT,
			14
		)
		makeText(
			slotRow,
			partSummary(part),
			UDim2.new(1, -(pillW + 62), 0, slotLineH),
			UDim2.fromOffset(52, 4 + slotLineH),
			F.REGULAR,
			pal.MUTED,
			Enum.TextXAlignment.Left,
			UiKit.MIN_BODY_TEXT,
			14
		)

		local tierPill = makeText(
			slotRow,
			if part.price > 0 then tr("GARAGE_TAG_UPGRADED") else tr("GARAGE_TAG_STOCK"),
			UDim2.fromOffset(pillW, pillH),
			UDim2.new(1, -8, 0.5, 0),
			F.BOLD,
			pal.TEXT,
			Enum.TextXAlignment.Center,
			UiKit.MIN_BODY_TEXT,
			14
		)
		tierPill.AnchorPoint = Vector2.new(1, 0.5)
		tierPill.BackgroundTransparency = 0
		tierPill.BackgroundColor3 = if part.price > 0 then pal.BLUE else pal.TRACK
		tierPill.TextTruncate = Enum.TextTruncate.AtEnd
		local tpCorner = Instance.new("UICorner")
		tpCorner.CornerRadius = UDim.new(0, 6)
		tpCorner.Parent = tierPill
	end
end

local function renderPaintAndSkinsSection(
	body: ScrollingFrame,
	PaintConfig: any,
	VehicleSkins: any,
	Remotes: any,
	compact: boolean,
	rerender: () -> ()
)
	local pal = UiKit.PALETTE
	makeSectionHeader(body, 40, tr("GARAGE_PAINT_HEADER"))
	local swatchGridHolder = Instance.new("Frame")
	swatchGridHolder.LayoutOrder = 45
	swatchGridHolder.Size = UDim2.new(1, -8, 0, 0)
	swatchGridHolder.AutomaticSize = Enum.AutomaticSize.Y
	swatchGridHolder.BackgroundColor3 = pal.CARD
	swatchGridHolder.Parent = body
	local sgCorner = Instance.new("UICorner")
	sgCorner.CornerRadius = UDim.new(0, 8)
	sgCorner.Parent = swatchGridHolder
	local sgPad = Instance.new("UIPadding")
	sgPad.PaddingTop = UDim.new(0, 8)
	sgPad.PaddingBottom = UDim.new(0, 8)
	sgPad.PaddingLeft = UDim.new(0, 8)
	sgPad.PaddingRight = UDim.new(0, 8)
	sgPad.Parent = swatchGridHolder

	local swatchH = math.max(54, UiKit.fontSize(30) + 18)
	local swatchW = if compact
		then math.max(84, UiKit.fontSize(62))
		else math.max(92, UiKit.fontSize(68))
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(swatchW, swatchH)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = swatchGridHolder

	for i, entry in PaintConfig.COLORS do
		local matchedSkin = if VehicleSkins
			then SkinSwatches.matchPaint(entry.name, VehicleSkins)
			else nil
		local swatchLabel = if entry.requiresEntries
			then string.format(tr("GARAGE_PAINT_CODEX_FMT"), tostring(entry.requiresEntries))
			elseif entry.requiresDiscovery == "rush_orange" then tr("GARAGE_PAINT_RUSH")
			elseif entry.requiresDiscovery then tr("GARAGE_PAINT_SECRET")
			elseif entry.requiresItem then tr("GARAGE_PAINT_CRATE")
			else entry.name
		local swatchFg = SkinSwatches.readableTextOn(entry.color)
		local swatch = makeActionButton(
			swatchGridHolder,
			"Swatch" .. i,
			swatchLabel,
			grid.CellSize,
			UDim2.new(),
			entry.color,
			swatchFg,
			14
		)
		swatch.LayoutOrder = i
		swatch.TextYAlignment = Enum.TextYAlignment.Top
		swatch.TextStrokeTransparency = 1
		if matchedSkin then
			SkinSwatches.decorateSwatch(
				swatch,
				matchedSkin.finish,
				matchedSkin.rarity,
				matchedSkin.stripe,
				matchedSkin.glow,
				selectedSkinId == matchedSkin.id
			)
		end
		swatch.Activated:Connect(function()
			if matchedSkin then
				selectedSkinId = matchedSkin.id
			end
			if Remotes and typeof(Remotes.get) == "function" then
				local okPaint, paintRemote = pcall(Remotes.get, "SetPaint")
				if okPaint and paintRemote then
					paintRemote:FireServer(i)
				end
			end
		end)
		if entry.requiresItem then
			swatch.Visible = ReplicatedStorage:GetAttribute("RollsActive") == true
		end
	end

	if typeof(VehicleSkins) ~= "table" or typeof(VehicleSkins.SKINS) ~= "table" then
		return
	end

	makeSectionHeader(body, 46, tr("GARAGE_SKINS_HEADER"))
	local activeSkin = VehicleSkins.byId(selectedSkinId) or VehicleSkins.SKINS[1]
	local activePlate = SkinSwatches.PLATES[((selectedPlateIdx - 1) % #SkinSwatches.PLATES) + 1]

	local previewLineH = math.max(22, UiKit.fontSize(16) + 8)
	local previewH = math.max(60, previewLineH * 2 + 18)
	local plateW = math.max(104, UiKit.fontSize(78))
	local skinPreviewBar = Instance.new("Frame")
	skinPreviewBar.LayoutOrder = 47
	skinPreviewBar.Size = UDim2.new(1, -8, 0, previewH)
	skinPreviewBar.BackgroundColor3 = pal.CARD
	skinPreviewBar.Parent = body
	local spbCorner = Instance.new("UICorner")
	spbCorner.CornerRadius = UDim.new(0, 8)
	spbCorner.Parent = skinPreviewBar

	local skinChip = Instance.new("Frame")
	skinChip.Position = UDim2.fromOffset(8, math.floor((previewH - 36) / 2))
	skinChip.Size = UDim2.fromOffset(36, 36)
	skinChip.BackgroundColor3 = activeSkin.color
	skinChip.Parent = skinPreviewBar
	local scRound = Instance.new("UICorner")
	scRound.CornerRadius = UDim.new(0, 6)
	scRound.Parent = skinChip
	local scStroke = Instance.new("UIStroke")
	scStroke.Thickness = 2
	scStroke.Color = activeSkin.glow or SkinSwatches.rarityColor(activeSkin.rarity)
	scStroke.Parent = skinChip

	makeText(
		skinPreviewBar,
		string.format(
			"%s  \u{00B7}  %s (%s)",
			activeSkin.name,
			SkinSwatches.rarityLabel(activeSkin.rarity),
			SkinSwatches.finishLabel(activeSkin.finish)
		),
		UDim2.new(1, -(plateW + 68), 0, previewLineH),
		UDim2.fromOffset(52, 8),
		F.BOLD,
		pal.TEXT,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		14
	)
	makeText(
		skinPreviewBar,
		activeSkin.note or tr("GARAGE_SKIN_PREVIEW_DEFAULT"),
		UDim2.new(1, -(plateW + 68), 0, previewLineH),
		UDim2.fromOffset(52, 8 + previewLineH),
		F.REGULAR,
		pal.MUTED,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		14
	)

	local plateBtn = makeActionButton(
		skinPreviewBar,
		"PlatePreview",
		activePlate.code,
		UDim2.fromOffset(plateW, GarageInspect.MIN_TOUCH_TARGET),
		UDim2.new(1, -8, 0.5, 0),
		activePlate.bg,
		activePlate.fg,
		14
	)
	plateBtn.AnchorPoint = Vector2.new(1, 0.5)
	plateBtn.Font = F.TITLE
	local pbStroke = Instance.new("UIStroke")
	pbStroke.Thickness = 1.5
	pbStroke.Color = activePlate.fg
	pbStroke.Parent = plateBtn
	plateBtn.Activated:Connect(function()
		selectedPlateIdx = (selectedPlateIdx % #SkinSwatches.PLATES) + 1
		rerender()
	end)

	local skinsHolder = Instance.new("Frame")
	skinsHolder.LayoutOrder = 48
	skinsHolder.Size = UDim2.new(1, -8, 0, 0)
	skinsHolder.AutomaticSize = Enum.AutomaticSize.Y
	skinsHolder.BackgroundColor3 = pal.CARD
	skinsHolder.Parent = body
	local shCorner = Instance.new("UICorner")
	shCorner.CornerRadius = UDim.new(0, 8)
	shCorner.Parent = skinsHolder
	local shPad = Instance.new("UIPadding")
	shPad.PaddingTop = UDim.new(0, 8)
	shPad.PaddingBottom = UDim.new(0, 8)
	shPad.PaddingLeft = UDim.new(0, 8)
	shPad.PaddingRight = UDim.new(0, 8)
	shPad.Parent = skinsHolder

	local skinGrid = Instance.new("UIGridLayout")
	skinGrid.CellSize = UDim2.fromOffset(swatchW, swatchH)
	skinGrid.CellPadding = UDim2.fromOffset(6, 6)
	skinGrid.SortOrder = Enum.SortOrder.LayoutOrder
	skinGrid.Parent = skinsHolder

	for idx, sk in VehicleSkins.SKINS do
		local skinFg = SkinSwatches.readableTextOn(sk.color)
		local sBtn = makeActionButton(
			skinsHolder,
			"Skin_" .. sk.id,
			sk.name,
			skinGrid.CellSize,
			UDim2.new(),
			sk.color,
			skinFg,
			14
		)
		sBtn.LayoutOrder = idx
		sBtn.TextYAlignment = Enum.TextYAlignment.Top
		sBtn.TextStrokeTransparency = 1
		SkinSwatches.decorateSwatch(
			sBtn,
			sk.finish,
			sk.rarity,
			sk.stripe,
			sk.glow,
			selectedSkinId == sk.id
		)
		sBtn.Activated:Connect(function()
			selectedSkinId = sk.id
			rerender()
		end)
	end
end

local function renderRenameSection(
	body: ScrollingFrame,
	vehicleId: string,
	customNames: { [string]: string },
	rerender: () -> ()
)
	local pal = UiKit.PALETTE
	makeSectionHeader(body, 50, tr("GARAGE_RENAME_HEADER"))
	local noteH = math.max(22, math.ceil(28 * UiKit.textScale()))
	local renameCard = Instance.new("Frame")
	renameCard.LayoutOrder = 55
	renameCard.Size = UDim2.new(1, -8, 0, math.max(84, 62 + noteH + 8))
	renameCard.BackgroundColor3 = pal.CARD
	renameCard.Parent = body
	local rcCorner = Instance.new("UICorner")
	rcCorner.CornerRadius = UDim.new(0, 8)
	rcCorner.Parent = renameCard

	local nameBox = Instance.new("TextBox")
	nameBox.Name = "RenameBox"
	nameBox.Position = UDim2.fromOffset(8, 8)
	nameBox.Size = UDim2.new(1, -156, 0, GarageInspect.MIN_TOUCH_TARGET)
	nameBox.BackgroundColor3 = pal.TRACK
	nameBox.TextColor3 = pal.TEXT
	nameBox.PlaceholderColor3 = pal.MUTED
	nameBox.PlaceholderText = tr("GARAGE_RENAME_PLACEHOLDER")
	nameBox.Text = customNames[vehicleId] or ""
	nameBox.ClearTextOnFocus = false
	nameBox.Font = F.BODY
	nameBox.TextScaled = true
	nameBox.Parent = renameCard
	local nbCorner = Instance.new("UICorner")
	nbCorner.CornerRadius = UDim.new(0, 6)
	nbCorner.Parent = nameBox
	local nbLim = Instance.new("UITextSizeConstraint")
	nbLim.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
	nbLim.MinTextSize = UiKit.MIN_BODY_TEXT
	nbLim.Parent = nameBox

	local applyBtn = makeActionButton(
		renameCard,
		"ApplyRename",
		tr("SAVE"),
		UDim2.fromOffset(66, GarageInspect.MIN_TOUCH_TARGET),
		UDim2.new(1, -78, 0, 8),
		pal.GREEN,
		pal.TEXT,
		14
	)
	applyBtn.AnchorPoint = Vector2.new(1, 0)

	local resetBtn = makeActionButton(
		renameCard,
		"ResetRename",
		tr("RESET"),
		UDim2.fromOffset(64, GarageInspect.MIN_TOUCH_TARGET),
		UDim2.new(1, -8, 0, 8),
		pal.ROW,
		pal.MUTED,
		14
	)
	resetBtn.AnchorPoint = Vector2.new(1, 0)
	resetBtn.Font = F.BODY

	local note = makeText(
		renameCard,
		if customNames[vehicleId]
			then tr("GARAGE_RENAME_NOTE_ACTIVE")
			else tr("GARAGE_RENAME_NOTE_IDLE"),
		UDim2.new(1, -16, 0, noteH),
		UDim2.fromOffset(8, 58),
		F.REGULAR,
		pal.MUTED,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		14
	)
	note.TextWrapped = true

	applyBtn.Activated:Connect(function()
		local clean = GarageInspect.sanitizeName(nameBox.Text)
		if clean == "" then
			customNames[vehicleId] = nil
		else
			customNames[vehicleId] = clean
		end
		rerender()
	end)

	resetBtn.Activated:Connect(function()
		customNames[vehicleId] = nil
		rerender()
	end)
end

local function renderSeasonMenusSection(
	body: ScrollingFrame,
	player: Player,
	panel: Frame,
	compact: boolean
)
	local pal = UiKit.PALETTE
	makeSectionHeader(body, 60, tr("GARAGE_PANELS_HEADER"))
	local holder = Instance.new("Frame")
	holder.Name = "SeasonMenusSection"
	holder.LayoutOrder = 65
	holder.Size = UDim2.new(1, -8, 0, 0)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.BackgroundColor3 = pal.CARD
	holder.Parent = body
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = holder
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingBottom = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = holder

	local grid = Instance.new("UIGridLayout")
	local menuCellH = math.max(GarageInspect.MIN_TOUCH_TARGET, UiKit.fontSize(26) + 16)
	local menuCellW = if compact
		then math.max(124, UiKit.fontSize(96))
		else math.max(136, UiKit.fontSize(106))
	grid.CellSize = UDim2.fromOffset(menuCellW, menuCellH)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = holder

	for i, target in SEASON_MENU_TARGETS do
		local rawLabel = Strings.t(target.labelKey)
		local btnText = if rawLabel == target.labelKey then target.fallbackLabel else rawLabel
		local btn = makeActionButton(
			holder,
			target.id .. "MenuBtn",
			btnText,
			grid.CellSize,
			UDim2.new(),
			pal.ROW_ACTIVE,
			pal.GOLD,
			14
		)
		btn.LayoutOrder = i
		btn.Activated:Connect(function()
			local pGui = player:FindFirstChildOfClass("PlayerGui")
				or player:FindFirstChild("PlayerGui")
			if GarageInspect.fireToggleEvent(pGui, target.gui, target.event) then
				panel.Visible = false
			end
		end)
	end
end

function GarageInspect.refreshBody(
	panel: Frame,
	body: ScrollingFrame,
	title: TextLabel,
	player: Player,
	Vehicles: any,
	Parts: any,
	PaintConfig: any,
	Remotes: any,
	fittedBySlot: { [string]: string },
	customNames: { [string]: string },
	VehicleSkins: any?,
	onRetry: (() -> ())?
)
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local function rerender()
		if onRetry then
			onRetry()
		else
			GarageInspect.refreshBody(
				panel,
				body,
				title,
				player,
				Vehicles,
				Parts,
				PaintConfig,
				Remotes,
				fittedBySlot,
				customNames,
				VehicleSkins,
				onRetry
			)
		end
	end

	local truck = GarageInspect.findOwnedTruck(player.UserId)
	local vehicleId: string? = nil
	if truck then
		local vType = truck:GetAttribute("VehicleType")
		vehicleId = if typeof(vType) == "string" then vType else ""
	end

	local bumperId = fittedBySlot.bumper
	local bumperPart = if typeof(Parts) == "table" and typeof(bumperId) == "string"
		then Parts.byId(bumperId)
		else nil

	local detail = GarageInspect.buildDetail(Vehicles, vehicleId, {
		customName = if vehicleId then customNames[vehicleId] else nil,
		partSpeed = if truck then truck:GetAttribute("PartSpeed") :: number? else nil,
		partMud = if truck then truck:GetAttribute("PartMud") :: number? else nil,
		cargoWeight = if truck then truck:GetAttribute("CargoWeight") :: number? else nil,
		cargoCapacity = if truck then truck:GetAttribute("CargoCapacity") :: number? else nil,
		conditionPct = if truck then truck:GetAttribute("ConditionPct") :: number? else nil,
		towSlowdown = if bumperPart then bumperPart.towSlowdown else nil,
		trailerHitched = truck ~= nil and truck:GetAttribute("TrailerHitched") == true,
		inMud = truck ~= nil and truck:GetAttribute("InMud") == true,
	})

	title.Text = detail.headerTitle

	local cam = Workspace.CurrentCamera
	local viewportX = if cam then cam.ViewportSize.X else 1920
	local compact = IconSheet.isCompactCard(viewportX)

	local pal = UiKit.PALETTE
	if detail.status == "error" then
		renderStateCard(
			body,
			detail.title,
			detail.errorMessage or GarageInspect.ERROR_MESSAGE,
			detail.iconKey,
			pal.ERROR,
			"RetryButton",
			tr("RETRY"),
			pal.RED,
			rerender
		)
		renderSeasonMenusSection(body, player, panel, compact)
		return
	end

	if detail.status == "empty" then
		renderStateCard(
			body,
			detail.title,
			detail.emptyMessage or GarageInspect.EMPTY_MESSAGE,
			detail.iconKey,
			pal.GOLD,
			"RefreshButton",
			tr("GARAGE_REFRESH"),
			pal.BLUE,
			rerender
		)
		renderSeasonMenusSection(body, player, panel, compact)
		return
	end

	renderStatusCard(body, detail, compact)
	renderTurntableSection(body, detail, truck, panel, compact)
	renderStatsSection(body, detail, compact)

	if typeof(Parts) == "table" and typeof(Parts.SLOTS) == "table" then
		renderPartSlotsSection(body, Parts, fittedBySlot)
	end

	if typeof(PaintConfig) == "table" and typeof(PaintConfig.COLORS) == "table" then
		renderPaintAndSkinsSection(body, PaintConfig, VehicleSkins, Remotes, compact, rerender)
	end

	if detail.vehicleId then
		renderRenameSection(body, detail.vehicleId, customNames, rerender)
	end

	renderSeasonMenusSection(body, player, panel, compact)
end

function GarageInspect.mount(panel: Frame, button: TextButton)
	local player = Players.LocalPlayer
	local okRemotes, Remotes = pcall(function()
		return require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
	end)
	local okCfg, Vehicles, Parts, PaintConfig, VehicleSkins = loadConfigs()

	local mountPal = UiKit.PALETTE
	button.Text = tr("GARAGE_BUTTON")
	panel.Name = "GaragePanel"
	panel.BackgroundColor3 = mountPal.INK
	for _, child in panel:GetChildren() do
		if not child:IsA("UIStroke") and not child:IsA("UICorner") then
			child:Destroy()
		end
	end
	UiKit.fit(panel, 480, 420)
	UiKit.enforce(panel)

	local panelScale = Instance.new("UIScale")
	panelScale.Name = "PanelScale"
	panelScale.Scale = 1
	panelScale.Parent = panel

	local title = makeText(
		panel,
		tr("GARAGE_TITLE"),
		UDim2.new(1, -60, 0, 40),
		UDim2.fromOffset(12, 4),
		F.TITLE,
		mountPal.GOLD,
		Enum.TextXAlignment.Left,
		UiKit.MIN_BODY_TEXT,
		20
	)

	local close = makeActionButton(
		panel,
		"Close",
		tr("CLOSE"),
		UDim2.fromOffset(GarageInspect.MIN_TOUCH_TARGET, GarageInspect.MIN_TOUCH_TARGET),
		UDim2.new(1, -50, 0, 4),
		mountPal.RED,
		mountPal.TEXT,
		16
	)
	close.Activated:Connect(function()
		panel.Visible = false
	end)

	local body = Instance.new("ScrollingFrame")
	body.Size = UDim2.new(1, -16, 1, -56)
	body.Position = UDim2.fromOffset(8, 48)
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.ScrollBarThickness = 6
	body.Selectable = false
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.CanvasSize = UDim2.new()
	body.Parent = panel
	ShopCardHelper.connectScrollIntoView(body, false, 8)

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body

	UiKit.focusOnOpen(panel, function()
		return pickFirstButton(panel, close)
	end)
	UiKit.closeOnB(panel)

	local fittedBySlot: { [string]: string } = {}
	local customNames: { [string]: string } = {}
	local trackedTruck: Model? = nil
	local truckConn: RBXScriptConnection? = nil

	local function refresh()
		if not okCfg then
			okCfg, Vehicles, Parts, PaintConfig, VehicleSkins = loadConfigs()
		end
		GarageInspect.refreshBody(
			panel,
			body,
			title,
			player,
			Vehicles,
			Parts,
			PaintConfig,
			if okRemotes then Remotes else nil,
			fittedBySlot,
			customNames,
			VehicleSkins,
			refresh
		)
		local currentTruck = GarageInspect.findOwnedTruck(player.UserId)
		if currentTruck ~= trackedTruck then
			if truckConn then
				truckConn:Disconnect()
				truckConn = nil
			end
			trackedTruck = currentTruck
			if currentTruck then
				truckConn = currentTruck.AttributeChanged:Connect(function()
					if panel.Visible then
						refresh()
					end
				end)
			end
		end
		if panel.Visible and UserInputService.GamepadEnabled then
			local sel = GuiService.SelectedObject
			if not sel or not sel:IsDescendantOf(panel) then
				task.defer(function()
					if panel.Visible then
						GuiService.SelectedObject = pickFirstButton(panel, close)
					end
				end)
			end
		end
	end

	if okRemotes and Remotes and typeof(Remotes.get) == "function" then
		local okEv, partsEvent = pcall(Remotes.get, "PartsState")
		if okEv and partsEvent and partsEvent.OnClientEvent then
			partsEvent.OnClientEvent:Connect(function(payload: unknown)
				if typeof(payload) == "table" then
					local data = payload :: { fitted: unknown }
					if typeof(data.fitted) == "table" then
						fittedBySlot = data.fitted :: { [string]: string }
						if panel.Visible then
							refresh()
						end
					end
				end
			end)
		end
	end

	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
			priorRatiosByBody[body] = {}
			refresh()
			if not Motion.isReduced(player) then
				panelScale.Scale = 0.96
				Motion.tween(
					panelScale,
					TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Scale = 1 },
					{ player = player }
				)
			else
				panelScale.Scale = 1
			end
		else
			priorRatiosByBody[body] = nil
			panelScale.Scale = 1
			if
				button
				and button.Visible
				and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
			then
				GuiService.SelectedObject = button
			end
		end
	end)

	UiKit.onPaletteChanged(function()
		local pal = UiKit.PALETTE
		panel.BackgroundColor3 = pal.INK
		title.TextColor3 = pal.GOLD
		close.BackgroundColor3 = pal.RED
		close.TextColor3 = pal.TEXT
		local stroke = panel:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = pal.GOLD
		end
		if panel.Visible then
			refresh()
		end
	end)

	Workspace.ChildAdded:Connect(function(child)
		if panel.Visible and child:IsA("Model") then
			task.defer(refresh)
		end
	end)
	Workspace.ChildRemoved:Connect(function(child)
		if panel.Visible and child == trackedTruck then
			refresh()
		end
	end)

	local camConn: RBXScriptConnection? = nil
	local function bindCameraViewport(cam: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				UiKit.fit(panel, 480, 420)
				if panel.Visible then
					refresh()
				end
			end)
		end
	end
	bindCameraViewport(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCameraViewport(Workspace.CurrentCamera)
		UiKit.fit(panel, 480, 420)
		if panel.Visible then
			refresh()
		end
	end)

	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(function()
		local titleLim = title:FindFirstChildOfClass("UITextSizeConstraint")
		if titleLim then
			titleLim.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(20))
			titleLim.MinTextSize = UiKit.MIN_BODY_TEXT
		end
		local closeLim = close:FindFirstChildOfClass("UITextSizeConstraint")
		if closeLim then
			closeLim.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(16))
			closeLim.MinTextSize = UiKit.MIN_BODY_TEXT
		end
		if panel.Visible then
			refresh()
		end
	end)
end

return GarageInspect
