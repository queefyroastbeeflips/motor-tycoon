--!strict
-- Pure formatting & layout helper for WeeklyBoard, CarShowBoard, and right-side HUD clearance (G65 / C58 / C68).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Minimap = require(Config:WaitForChild("Minimap"))
local Strings = require(script.Parent:WaitForChild("Strings"))

local WeeklyBoardHelper = {}

export type EncodedRow = {
	rank: number,
	name: string,
	value: string,
}

local function trim(s: string): string
	local a = string.gsub(s, "^%s+", "")
	return (string.gsub(a, "%s+$", ""))
end

-- Parses "Name:value|Name:value" attributes into ordered ranked entries (default cap 10).
function WeeklyBoardHelper.parseEncodedRows(raw: unknown, maxRows: number?): { EncodedRow }
	if typeof(raw) ~= "string" or raw == "" then
		return {}
	end
	local limit = if typeof(maxRows) == "number" and maxRows > 0 then math.floor(maxRows) else 10
	local out: { EncodedRow } = {}
	for chunk in string.gmatch(raw, "[^|]+") do
		local name, value = string.match(chunk, "^(.-):([^:]+)$")
		if name and value then
			local cleanName = trim(name)
			local cleanValue = trim(value)
			if cleanName ~= "" and cleanValue ~= "" then
				table.insert(out, {
					rank = #out + 1,
					name = cleanName,
					value = cleanValue,
				})
				if #out >= limit then
					break
				end
			end
		end
	end
	return out
end

-- Trophy tag for top 3 places ([1], [2], [3]) and clean numbered lines afterwards.
function WeeklyBoardHelper.trophyPrefix(rank: number): string
	if rank == 1 then
		return "[1] "
	elseif rank == 2 then
		return "[2] "
	elseif rank == 3 then
		return "[3] "
	end
	return string.format("%d. ", math.max(1, math.floor(rank)))
end

local function formatDisplayName(name: string, starMap: { [string]: number }?): string
	if typeof(starMap) ~= "table" then
		return name
	end
	local stars = starMap[name]
	if typeof(stars) == "number" and stars == stars and stars >= 1 then
		return string.format("%s [\u{2605}%d]", name, math.floor(stars))
	end
	return name
end

function WeeklyBoardHelper.formatSection(
	header: string,
	raw: unknown,
	unitSuffix: string?,
	maxRows: number?,
	starMap: { [string]: number }?
): string
	local rows = WeeklyBoardHelper.parseEncodedRows(raw, maxRows)
	if #rows == 0 then
		return ""
	end
	local suffix = if typeof(unitSuffix) == "string" then unitSuffix else ""
	local lines: { string } = { header }
	for _, row in rows do
		table.insert(
			lines,
			string.format(
				"%s%s - %s%s",
				WeeklyBoardHelper.trophyPrefix(row.rank),
				formatDisplayName(row.name, starMap),
				row.value,
				suffix
			)
		)
	end
	return table.concat(lines, "\n")
end

-- Builds combined WeeklyBoard text from WeeklyBoard, WeeklyHaulTop, and WeeklyRescueTop attributes.
function WeeklyBoardHelper.buildWeeklyText(
	weeklyBoard: unknown,
	weeklyHaulTop: unknown,
	weeklyRescueTop: unknown,
	starMap: { [string]: number }?
): string
	local sections: { string } = {}
	if typeof(weeklyBoard) == "string" and trim(weeklyBoard) ~= "" then
		table.insert(sections, Strings.t("WEEKLY_BOARD_TITLE") .. "\n" .. trim(weeklyBoard))
	end
	local haul = WeeklyBoardHelper.formatSection(
		Strings.t("WEEKLY_HAUL_HEADER"),
		weeklyHaulTop,
		" " .. Strings.t("WEEKLY_HAUL_UNIT"),
		5,
		starMap
	)
	if haul ~= "" then
		table.insert(sections, haul)
	end
	local rescue = WeeklyBoardHelper.formatSection(
		Strings.t("WEEKLY_RESCUE_HEADER"),
		weeklyRescueTop,
		" " .. Strings.t("WEEKLY_RESCUE_UNIT"),
		5,
		starMap
	)
	if rescue ~= "" then
		table.insert(sections, rescue)
	end
	return table.concat(sections, "\n\n")
end

-- Safe right-edge Y below MinimapRing + ExploredLabel chip so boards never overlap the minimap.
function WeeklyBoardHelper.rightDockTopY(viewportY: number, isPhone: boolean): number
	local minimapSize = if viewportY > 0 and viewportY < 500
		then 100
		elseif isPhone then Minimap.SIZE_PHONE
		else Minimap.SIZE_PC
	return 14 + minimapSize + 42
end

-- Responsive slot positioning for compact right-side status chips (slot 1 = WeatherChip, slot 2 = NightWreckMarker).
-- Places chips left of MinimapRing on >= 520 px screens and stacks cleanly below MinimapRing on narrow phones.
function WeeklyBoardHelper.rightChipOffset(
	viewportX: number,
	viewportY: number,
	isPhone: boolean,
	slot: number
): (number, number)
	local minimapSize = if viewportY > 0 and viewportY < 500
		then 100
		elseif isPhone then Minimap.SIZE_PHONE
		else Minimap.SIZE_PC
	local safeSlot = math.max(1, math.floor(slot))
	if viewportX >= 520 then
		return -(14 + minimapSize + 10), 14 + (safeSlot - 1) * 32
	end
	return -14, WeeklyBoardHelper.rightDockTopY(viewportY, isPhone) + (safeSlot - 1) * 32
end

-- Safe right-edge Y for right-side boards (CarShowBoard, WeeklyBoard, EventResult),
-- stacking cleanly below active WeatherChip / NightWreckMarker chips on < 520 px screens.
function WeeklyBoardHelper.rightBoardOffsetY(
	viewportX: number,
	viewportY: number,
	isPhone: boolean,
	hasWeatherChip: boolean,
	hasNightChip: boolean
): number
	local topY = WeeklyBoardHelper.rightDockTopY(viewportY, isPhone)
	if viewportX < 520 then
		local chipCount = (if hasWeatherChip then 1 else 0) + (if hasNightChip then 1 else 0)
		if chipCount > 0 then
			topY += chipCount * 32 + 4
		end
	end
	return topY
end

function WeeklyBoardHelper.rightBoardWidth(viewportX: number, viewportY: number): number
	if viewportX < 520 then
		return math.clamp(math.floor(viewportX * 0.48), 160, 200)
	elseif viewportY > 0 and viewportY < 500 then
		return 184
	end
	return 200
end

-- Computes right-edge (offsetX, topY, width) for stacked boards.
-- On short landscape phones (e.g. 640x360), wraps overflow boards into a second column left of the main stack.
function WeeklyBoardHelper.rightBoardPlacement(
	viewportX: number,
	viewportY: number,
	isPhone: boolean,
	hasWeatherChip: boolean,
	hasNightChip: boolean,
	priorHeights: { number },
	selfHeight: number
): (number, number, number)
	local dockTopY = WeeklyBoardHelper.rightBoardOffsetY(
		viewportX,
		viewportY,
		isPhone,
		hasWeatherChip,
		hasNightChip
	)
	local width = WeeklyBoardHelper.rightBoardWidth(viewportX, viewportY)
	local gap = 8
	local col = 0
	local y = dockTopY
	local shortLandscape = viewportY > 0 and viewportY < 500 and viewportX >= 520
	local maxBottom = viewportY - 12
	for _, h in priorHeights do
		if shortLandscape and y > dockTopY and y + h > maxBottom then
			col += 1
			y = dockTopY
		end
		y += h + gap
	end
	if shortLandscape and y > dockTopY and y + selfHeight > maxBottom then
		col += 1
		y = dockTopY
	end
	local offsetX = if col == 0 then -14 else -(14 + width + 8)
	return offsetX, y, width
end

return WeeklyBoardHelper
