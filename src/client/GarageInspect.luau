--!strict
-- Garage & Vehicle Inspect UI panel (G12): stats bars, part slots, condition, paint swatches, and local nickname.
-- Uses only existing server remotes (SetPaint, PartsState); missing persistence/wear remotes are requested in docs/REMOTES.md.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local SkinSwatches = require(script.Parent:WaitForChild("SkinSwatches"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local P = UiKit.PALETTE
local F = UiKit.FONTS

local GarageInspect = {}
local selectedSkinId = "base_red"
local selectedPlateIdx = 1

export type StatBar = {
	id: string,
	label: string,
	valueText: string,
	fill: number,
	color: Color3,
}

local MAX_NAME_LEN = 20

function GarageInspect.sanitizeName(raw: string): string
	local trimmed = string.gsub(raw, "^%s+", "")
	trimmed = string.gsub(trimmed, "%s+$", "")
	trimmed = string.gsub(trimmed, "%c", "")
	if #trimmed > MAX_NAME_LEN then
		trimmed = string.sub(trimmed, 1, MAX_NAME_LEN)
	end
	return trimmed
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
	conditionPct: number?
): { StatBar }
	local speedMult = if typeof(partSpeed) == "number" and partSpeed > 0 then partSpeed else 1
	local mudBonus = if typeof(partMud) == "number" and partMud > 0 then partMud else 0
	local effSpeed = math.floor(vehicleDef.topSpeed * speedMult + 0.5)
	local effCap = if typeof(cargoCapacity) == "number" and cargoCapacity > 0
		then cargoCapacity
		else vehicleDef.maxCargoWeight
	local effOffRoad = math.clamp(vehicleDef.offRoad + mudBonus, 0, 1)
	local cond = math.clamp(if typeof(conditionPct) == "number" then conditionPct else 100, 0, 100)

	return {
		{
			id = "speed",
			label = Strings.t("GARAGE_STAT_SPEED"),
			valueText = string.format("%d studs/s", effSpeed),
			fill = math.clamp(effSpeed / 75, 0, 1),
			color = P.BLUE,
		},
		{
			id = "capacity",
			label = Strings.t("GARAGE_STAT_CAPACITY"),
			valueText = string.format("%d lbs", effCap),
			fill = math.clamp(effCap / 2600, 0, 1),
			color = P.GOLD,
		},
		{
			id = "offroad",
			label = Strings.t("GARAGE_STAT_OFFROAD"),
			valueText = string.format("%d%%", math.floor(effOffRoad * 100 + 0.5)),
			fill = effOffRoad,
			color = P.GREEN,
		},
		{
			id = "condition",
			label = Strings.t("GARAGE_STAT_CONDITION"),
			valueText = string.format("%d%%", math.floor(cond + 0.5)),
			fill = cond / 100,
			color = if cond >= 60 then P.GREEN elseif cond >= 30 then P.AMBER else P.RED,
		},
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
	return Strings.t("GARAGE_STOCK_PART")
end

function GarageInspect.mount(panel: Frame, button: TextButton)
	local player = Players.LocalPlayer
	local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
	local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
	local Vehicles = require(Config:WaitForChild("Vehicles"))
	local Parts = require(Config:WaitForChild("Parts"))
	local PaintConfig = require(Config:WaitForChild("Paint"))

	button.Text = Strings.t("GARAGE_BUTTON")
	panel.Name = "GaragePanel"
	panel.BackgroundColor3 = P.INK
	for _, child in panel:GetChildren() do
		if not child:IsA("UIStroke") and not child:IsA("UICorner") then
			child:Destroy()
		end
	end
	UiKit.fit(panel, 480, 420)
	UiKit.enforce(panel)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -60, 0, 40)
	title.Position = UDim2.fromOffset(12, 4)
	title.BackgroundTransparency = 1
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.TextColor3 = P.GOLD
	title.Font = F.TITLE
	title.TextScaled = true
	title.Text = Strings.t("GARAGE_TITLE")
	title.Parent = panel
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MaxTextSize = 20
	titleLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
	titleLimit.Parent = title

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Size = UDim2.fromOffset(44, 44)
	close.Position = UDim2.new(1, -50, 0, 4)
	close.BackgroundColor3 = P.RED
	close.TextColor3 = P.TEXT
	close.Font = F.BOLD
	close.TextScaled = true
	close.Text = Strings.t("CLOSE")
	close.Parent = panel
	local closeRound = Instance.new("UICorner")
	closeRound.CornerRadius = UDim.new(0, 8)
	closeRound.Parent = close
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

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body

	local fittedBySlot: { [string]: string } = {}
	local customNames: { [string]: string } = {}

	Remotes.get("PartsState").OnClientEvent:Connect(function(payload: unknown)
		if typeof(payload) == "table" then
			local data = payload :: { fitted: unknown }
			if typeof(data.fitted) == "table" then
				fittedBySlot = data.fitted :: { [string]: string }
				if panel.Visible then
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
						customNames
					)
				end
			end
		end
	end)

	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then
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
				customNames
			)
		end
	end)

	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			UiKit.fit(panel, 480, 420)
			if panel.Visible then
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
					customNames
				)
			end
		end)
	end
end

local function makeSectionHeader(parent: Instance, order: number, text: string)
	local lbl = Instance.new("TextLabel")
	lbl.LayoutOrder = order
	lbl.Size = UDim2.new(1, -8, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Font = F.BOLD
	lbl.TextColor3 = P.GOLD
	lbl.TextScaled = true
	lbl.Text = string.upper(text)
	lbl.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 13
	limit.MinTextSize = UiKit.MIN_READABLE_TEXT
	limit.Parent = lbl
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
	customNames: { [string]: string }
)
	for _, child in body:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local truck = GarageInspect.findOwnedTruck(player.UserId)
	local vehicleId = if truck and typeof(truck:GetAttribute("VehicleType")) == "string"
		then truck:GetAttribute("VehicleType") :: string
		else "StarterPickup"
	local vehicleDef = Vehicles[vehicleId] or Vehicles.StarterPickup
	local activeName = customNames[vehicleId] or vehicleDef.displayName
	title.Text = Strings.fmt("GARAGE_TITLE_FMT", activeName)

	local cam = Workspace.CurrentCamera
	local viewportX = if cam then cam.ViewportSize.X else 1920
	local compact = IconSheet.isCompactCard(viewportX)

	-- 1. Condition & Live Load Status card
	local condPctAttr = if truck then truck:GetAttribute("ConditionPct") else nil
	local condPct = if typeof(condPctAttr) == "number" then condPctAttr else 100
	local loadWeight = if truck and typeof(truck:GetAttribute("CargoWeight")) == "number"
		then truck:GetAttribute("CargoWeight") :: number
		else 0
	local loadCap = if truck and typeof(truck:GetAttribute("CargoCapacity")) == "number"
		then truck:GetAttribute("CargoCapacity") :: number
		else vehicleDef.maxCargoWeight
	local hitched = truck ~= nil and truck:GetAttribute("TrailerHitched") == true
	local inMud = truck ~= nil and truck:GetAttribute("InMud") == true

	local statusCard = Instance.new("Frame")
	statusCard.LayoutOrder = 10
	statusCard.Size = UDim2.new(1, -8, 0, if compact then 74 else 62)
	statusCard.BackgroundColor3 = P.CARD
	statusCard.Parent = body
	local scCorner = Instance.new("UICorner")
	scCorner.CornerRadius = UDim.new(0, 8)
	scCorner.Parent = statusCard
	IconSheet.createIconBadge(statusCard, "Wheel", 42, UDim2.new(0, 8, 0.5, -21), P.GOLD, false)

	local statusTitle = Instance.new("TextLabel")
	statusTitle.Position = UDim2.fromOffset(58, 6)
	statusTitle.Size = UDim2.new(1, -66, 0, 22)
	statusTitle.BackgroundTransparency = 1
	statusTitle.TextXAlignment = Enum.TextXAlignment.Left
	statusTitle.TextTruncate = Enum.TextTruncate.AtEnd
	statusTitle.Font = F.BOLD
	statusTitle.TextColor3 = P.TEXT
	statusTitle.TextScaled = true
	statusTitle.Text = if truck
		then string.format(
			"%s (%s)  \u{00B7}  Condition: %d%%",
			activeName,
			vehicleDef.displayName,
			condPct
		)
		else string.format("%s  \u{00B7}  %s", activeName, Strings.t("GARAGE_NOT_SPAWNED"))
	statusTitle.Parent = statusCard
	local stLimit = Instance.new("UITextSizeConstraint")
	stLimit.MaxTextSize = 15
	stLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
	stLimit.Parent = statusTitle

	local flags = {}
	table.insert(flags, string.format("Bed: %d / %d lbs", loadWeight, loadCap))
	if vehicleDef.canTow then
		table.insert(flags, Strings.t("GARAGE_TOW_READY"))
	end
	if hitched then
		table.insert(flags, Strings.t("GARAGE_TRAILER_HITCHED"))
	end
	if inMud then
		table.insert(flags, Strings.t("GARAGE_IN_MUD"))
	end
	local statusSub = Instance.new("TextLabel")
	statusSub.Position = UDim2.fromOffset(58, 30)
	statusSub.Size = UDim2.new(1, -66, 0, 22)
	statusSub.BackgroundTransparency = 1
	statusSub.TextXAlignment = Enum.TextXAlignment.Left
	statusSub.TextTruncate = Enum.TextTruncate.AtEnd
	statusSub.Font = F.REGULAR
	statusSub.TextColor3 = P.MUTED
	statusSub.TextScaled = true
	statusSub.Text = table.concat(flags, "  \u{00B7}  ")
	statusSub.Parent = statusCard
	local subLimit = Instance.new("UITextSizeConstraint")
	subLimit.MaxTextSize = 13
	subLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
	subLimit.Parent = statusSub

	-- 2. Stats Bars
	makeSectionHeader(body, 20, Strings.t("GARAGE_STATS_HEADER"))
	local statsContainer = Instance.new("Frame")
	statsContainer.LayoutOrder = 25
	statsContainer.Size = UDim2.new(1, -8, 0, 124)
	statsContainer.BackgroundColor3 = P.CARD
	statsContainer.Parent = body
	local stcCorner = Instance.new("UICorner")
	stcCorner.CornerRadius = UDim.new(0, 8)
	stcCorner.Parent = statsContainer

	local bars = GarageInspect.statsFor(
		vehicleDef,
		if truck then truck:GetAttribute("PartSpeed") :: number? else nil,
		if truck then truck:GetAttribute("PartMud") :: number? else nil,
		loadCap,
		condPct
	)
	for i, bar in bars do
		local y = 8 + (i - 1) * 28
		local rowLbl = Instance.new("TextLabel")
		rowLbl.Position = UDim2.fromOffset(10, y)
		rowLbl.Size = UDim2.fromOffset(108, 22)
		rowLbl.BackgroundTransparency = 1
		rowLbl.TextXAlignment = Enum.TextXAlignment.Left
		rowLbl.Font = F.BODY
		rowLbl.TextColor3 = P.TEXT
		rowLbl.TextScaled = true
		rowLbl.Text = bar.label
		rowLbl.Parent = statsContainer
		local rLim = Instance.new("UITextSizeConstraint")
		rLim.MaxTextSize = 13
		rLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		rLim.Parent = rowLbl

		local track = Instance.new("Frame")
		track.Position = UDim2.fromOffset(122, y + 6)
		track.Size = UDim2.new(1, -214, 0, 10)
		track.BackgroundColor3 = P.TRACK
		track.Parent = statsContainer
		local trCorner = Instance.new("UICorner")
		trCorner.CornerRadius = UDim.new(1, 0)
		trCorner.Parent = track

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(bar.fill, 1)
		fill.BackgroundColor3 = bar.color
		fill.Parent = track
		local flCorner = Instance.new("UICorner")
		flCorner.CornerRadius = UDim.new(1, 0)
		flCorner.Parent = fill

		local valLbl = Instance.new("TextLabel")
		valLbl.AnchorPoint = Vector2.new(1, 0)
		valLbl.Position = UDim2.new(1, -10, 0, y)
		valLbl.Size = UDim2.fromOffset(78, 22)
		valLbl.BackgroundTransparency = 1
		valLbl.TextXAlignment = Enum.TextXAlignment.Right
		valLbl.Font = F.BOLD
		valLbl.TextColor3 = P.GOLD
		valLbl.TextScaled = true
		valLbl.Text = bar.valueText
		valLbl.Parent = statsContainer
		local vLim = Instance.new("UITextSizeConstraint")
		vLim.MaxTextSize = 13
		vLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		vLim.Parent = valLbl
	end

	-- 3. Fitted Part Slots (synced from PartsState or Stock defaults)
	makeSectionHeader(body, 30, Strings.t("GARAGE_SLOTS_HEADER"))
	for idx, slot in Parts.SLOTS do
		local partId = fittedBySlot[slot]
		local part = if typeof(partId) == "string" then Parts.byId(partId) else nil
		if not part then
			part = Parts.stockFor(slot)
		end
		local slotRow = Instance.new("Frame")
		slotRow.LayoutOrder = 30 + idx
		slotRow.Size = UDim2.new(1, -8, 0, 48)
		slotRow.BackgroundColor3 = P.ROW
		slotRow.Parent = body
		local srCorner = Instance.new("UICorner")
		srCorner.CornerRadius = UDim.new(0, 8)
		srCorner.Parent = slotRow

		IconSheet.createIconBadge(
			slotRow,
			IconSheet.keyForPart(slot),
			36,
			UDim2.fromOffset(8, 6),
			if part.price > 0 then P.GREEN else P.MUTED,
			false
		)
		local slotName = Instance.new("TextLabel")
		slotName.Position = UDim2.fromOffset(52, 4)
		slotName.Size = UDim2.new(1, -148, 0, 20)
		slotName.BackgroundTransparency = 1
		slotName.TextXAlignment = Enum.TextXAlignment.Left
		slotName.TextTruncate = Enum.TextTruncate.AtEnd
		slotName.Font = F.BOLD
		slotName.TextColor3 = P.TEXT
		slotName.TextScaled = true
		slotName.Text = string.format("%s: %s", Parts.SLOT_NAMES[slot] or slot, part.name)
		slotName.Parent = slotRow
		local snLim = Instance.new("UITextSizeConstraint")
		snLim.MaxTextSize = 14
		snLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		snLim.Parent = slotName

		local bonusLbl = Instance.new("TextLabel")
		bonusLbl.Position = UDim2.fromOffset(52, 24)
		bonusLbl.Size = UDim2.new(1, -148, 0, 18)
		bonusLbl.BackgroundTransparency = 1
		bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
		bonusLbl.TextTruncate = Enum.TextTruncate.AtEnd
		bonusLbl.Font = F.REGULAR
		bonusLbl.TextColor3 = P.MUTED
		bonusLbl.TextScaled = true
		bonusLbl.Text = partSummary(part)
		bonusLbl.Parent = slotRow
		local blLim = Instance.new("UITextSizeConstraint")
		blLim.MaxTextSize = 12
		blLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		blLim.Parent = bonusLbl

		local tierPill = Instance.new("TextLabel")
		tierPill.AnchorPoint = Vector2.new(1, 0.5)
		tierPill.Position = UDim2.new(1, -8, 0.5, 0)
		tierPill.Size = UDim2.fromOffset(84, 24)
		tierPill.BackgroundColor3 = if part.price > 0 then P.BLUE else P.TRACK
		tierPill.Font = F.BOLD
		tierPill.TextColor3 = P.TEXT
		tierPill.TextScaled = true
		tierPill.Text = if part.price > 0
			then Strings.t("GARAGE_TAG_UPGRADED")
			else Strings.t("GARAGE_TAG_STOCK")
		tierPill.Parent = slotRow
		local tpCorner = Instance.new("UICorner")
		tpCorner.CornerRadius = UDim.new(0, 6)
		tpCorner.Parent = tierPill
		local tpLim = Instance.new("UITextSizeConstraint")
		tpLim.MaxTextSize = 12
		tpLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		tpLim.Parent = tierPill
	end

	-- 4. Paint Swatches (SetPaint remote)
	makeSectionHeader(body, 40, Strings.t("GARAGE_PAINT_HEADER"))
	local swatchGridHolder = Instance.new("Frame")
	swatchGridHolder.LayoutOrder = 45
	swatchGridHolder.Size = UDim2.new(1, -8, 0, 0)
	swatchGridHolder.AutomaticSize = Enum.AutomaticSize.Y
	swatchGridHolder.BackgroundColor3 = P.CARD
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

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = if compact then UDim2.fromOffset(66, 44) else UDim2.fromOffset(78, 44)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = swatchGridHolder

	local VehicleSkins = require(
		ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("VehicleSkins")
	)

	for i, entry in PaintConfig.COLORS do
		local matchedSkin = SkinSwatches.matchPaint(entry.name, VehicleSkins)
		local swatch = Instance.new("TextButton")
		swatch.Name = "Swatch" .. i
		swatch.LayoutOrder = i
		swatch.BackgroundColor3 = entry.color
		swatch.Font = F.BOLD
		swatch.TextColor3 = P.TEXT
		swatch.TextStrokeTransparency = 0.35
		swatch.Text = if entry.requiresEntries
			then "Codex " .. entry.requiresEntries
			elseif entry.requiresDiscovery == "rush_orange" then "Rush"
			elseif entry.requiresDiscovery then "Secret"
			elseif entry.requiresItem then "Crate"
			else entry.name
		swatch.TextScaled = true
		swatch.Parent = swatchGridHolder
		local swCorner = Instance.new("UICorner")
		swCorner.CornerRadius = UDim.new(0, 6)
		swCorner.Parent = swatch
		local swLim = Instance.new("UITextSizeConstraint")
		swLim.MaxTextSize = 12
		swLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		swLim.Parent = swatch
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
			Remotes.get("SetPaint"):FireServer(i)
		end)
		if entry.requiresItem then
			swatch.Visible = ReplicatedStorage:GetAttribute("RollsActive") == true
		end
	end

	-- 4b. Vehicle Skin Finishes & Number Plates (G21 preview wired to Config/VehicleSkins)
	makeSectionHeader(body, 46, "Skin Finishes & Plates")
	local activeSkin = VehicleSkins.byId(selectedSkinId) or VehicleSkins.SKINS[1]
	local activePlate = SkinSwatches.PLATES[((selectedPlateIdx - 1) % #SkinSwatches.PLATES) + 1]

	local skinPreviewBar = Instance.new("Frame")
	skinPreviewBar.LayoutOrder = 47
	skinPreviewBar.Size = UDim2.new(1, -8, 0, 52)
	skinPreviewBar.BackgroundColor3 = P.CARD
	skinPreviewBar.Parent = body
	local spbCorner = Instance.new("UICorner")
	spbCorner.CornerRadius = UDim.new(0, 8)
	spbCorner.Parent = skinPreviewBar

	local skinChip = Instance.new("Frame")
	skinChip.Position = UDim2.fromOffset(8, 8)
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

	local skinDesc = Instance.new("TextLabel")
	skinDesc.Position = UDim2.fromOffset(52, 6)
	skinDesc.Size = UDim2.new(1, -172, 0, 20)
	skinDesc.BackgroundTransparency = 1
	skinDesc.TextXAlignment = Enum.TextXAlignment.Left
	skinDesc.TextTruncate = Enum.TextTruncate.AtEnd
	skinDesc.Font = F.BOLD
	skinDesc.TextColor3 = P.TEXT
	skinDesc.TextScaled = true
	skinDesc.Text = string.format(
		"%s  \u{00B7}  %s (%s)",
		activeSkin.name,
		SkinSwatches.rarityLabel(activeSkin.rarity),
		SkinSwatches.finishLabel(activeSkin.finish)
	)
	skinDesc.Parent = skinPreviewBar
	local sdLim = Instance.new("UITextSizeConstraint")
	sdLim.MaxTextSize = 13
	sdLim.MinTextSize = UiKit.MIN_READABLE_TEXT
	sdLim.Parent = skinDesc

	local skinSub = Instance.new("TextLabel")
	skinSub.Position = UDim2.fromOffset(52, 26)
	skinSub.Size = UDim2.new(1, -172, 0, 18)
	skinSub.BackgroundTransparency = 1
	skinSub.TextXAlignment = Enum.TextXAlignment.Left
	skinSub.TextTruncate = Enum.TextTruncate.AtEnd
	skinSub.Font = F.REGULAR
	skinSub.TextColor3 = P.MUTED
	skinSub.TextScaled = true
	skinSub.Text = activeSkin.note or "Cosmetic finish preview"
	skinSub.Parent = skinPreviewBar
	local ssLim = Instance.new("UITextSizeConstraint")
	ssLim.MaxTextSize = 11
	ssLim.MinTextSize = UiKit.MIN_READABLE_TEXT
	ssLim.Parent = skinSub

	local plateBtn = Instance.new("TextButton")
	plateBtn.Name = "PlatePreview"
	plateBtn.AnchorPoint = Vector2.new(1, 0.5)
	plateBtn.Position = UDim2.new(1, -8, 0.5, 0)
	plateBtn.Size = UDim2.fromOffset(104, 44)
	plateBtn.BackgroundColor3 = activePlate.bg
	plateBtn.TextColor3 = activePlate.fg
	plateBtn.Font = F.TITLE
	plateBtn.TextScaled = true
	plateBtn.Text = activePlate.code
	plateBtn.Parent = skinPreviewBar
	local pbCorner = Instance.new("UICorner")
	pbCorner.CornerRadius = UDim.new(0, 6)
	pbCorner.Parent = plateBtn
	local pbStroke = Instance.new("UIStroke")
	pbStroke.Thickness = 1.5
	pbStroke.Color = activePlate.fg
	pbStroke.Parent = plateBtn
	plateBtn.Activated:Connect(function()
		selectedPlateIdx = (selectedPlateIdx % #SkinSwatches.PLATES) + 1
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
			customNames
		)
	end)

	local skinsHolder = Instance.new("Frame")
	skinsHolder.LayoutOrder = 48
	skinsHolder.Size = UDim2.new(1, -8, 0, 0)
	skinsHolder.AutomaticSize = Enum.AutomaticSize.Y
	skinsHolder.BackgroundColor3 = P.CARD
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
	skinGrid.CellSize = if compact then UDim2.fromOffset(66, 44) else UDim2.fromOffset(78, 44)
	skinGrid.CellPadding = UDim2.fromOffset(6, 6)
	skinGrid.SortOrder = Enum.SortOrder.LayoutOrder
	skinGrid.Parent = skinsHolder

	for idx, sk in VehicleSkins.SKINS do
		local sBtn = Instance.new("TextButton")
		sBtn.Name = "Skin_" .. sk.id
		sBtn.LayoutOrder = idx
		sBtn.BackgroundColor3 = sk.color
		sBtn.Font = F.BOLD
		sBtn.TextColor3 = P.TEXT
		sBtn.TextStrokeTransparency = 0.35
		sBtn.Text = sk.name
		sBtn.TextScaled = true
		sBtn.Parent = skinsHolder
		local sbCorner = Instance.new("UICorner")
		sbCorner.CornerRadius = UDim.new(0, 6)
		sbCorner.Parent = sBtn
		local sbLim = Instance.new("UITextSizeConstraint")
		sbLim.MaxTextSize = 11
		sbLim.MinTextSize = UiKit.MIN_READABLE_TEXT
		sbLim.Parent = sBtn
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
				customNames
			)
		end)
	end

	-- 5. Rename (local session preview; server persist requested in docs/REMOTES.md)
	makeSectionHeader(body, 50, Strings.t("GARAGE_RENAME_HEADER"))
	local renameCard = Instance.new("Frame")
	renameCard.LayoutOrder = 55
	renameCard.Size = UDim2.new(1, -8, 0, 82)
	renameCard.BackgroundColor3 = P.CARD
	renameCard.Parent = body
	local rcCorner = Instance.new("UICorner")
	rcCorner.CornerRadius = UDim.new(0, 8)
	rcCorner.Parent = renameCard

	local nameBox = Instance.new("TextBox")
	nameBox.Name = "RenameBox"
	nameBox.Position = UDim2.fromOffset(8, 8)
	nameBox.Size = UDim2.new(1, -156, 0, 44)
	nameBox.BackgroundColor3 = P.TRACK
	nameBox.TextColor3 = P.TEXT
	nameBox.PlaceholderColor3 = P.MUTED
	nameBox.PlaceholderText = Strings.t("GARAGE_RENAME_PLACEHOLDER")
	nameBox.Text = customNames[vehicleId] or ""
	nameBox.ClearTextOnFocus = false
	nameBox.Font = F.BODY
	nameBox.TextScaled = true
	nameBox.Parent = renameCard
	local nbCorner = Instance.new("UICorner")
	nbCorner.CornerRadius = UDim.new(0, 6)
	nbCorner.Parent = nameBox
	local nbLim = Instance.new("UITextSizeConstraint")
	nbLim.MaxTextSize = 15
	nbLim.MinTextSize = UiKit.MIN_READABLE_TEXT
	nbLim.Parent = nameBox

	local applyBtn = Instance.new("TextButton")
	applyBtn.Name = "ApplyRename"
	applyBtn.AnchorPoint = Vector2.new(1, 0)
	applyBtn.Position = UDim2.new(1, -78, 0, 8)
	applyBtn.Size = UDim2.fromOffset(66, 44)
	applyBtn.BackgroundColor3 = P.GREEN
	applyBtn.Font = F.BOLD
	applyBtn.TextColor3 = P.TEXT
	applyBtn.TextScaled = true
	applyBtn.Text = Strings.t("SAVE")
	applyBtn.Parent = renameCard
	local abCorner = Instance.new("UICorner")
	abCorner.CornerRadius = UDim.new(0, 6)
	abCorner.Parent = applyBtn

	local resetBtn = Instance.new("TextButton")
	resetBtn.Name = "ResetRename"
	resetBtn.AnchorPoint = Vector2.new(1, 0)
	resetBtn.Position = UDim2.new(1, -8, 0, 8)
	resetBtn.Size = UDim2.fromOffset(64, 44)
	resetBtn.BackgroundColor3 = P.ROW
	resetBtn.Font = F.BODY
	resetBtn.TextColor3 = P.MUTED
	resetBtn.TextScaled = true
	resetBtn.Text = Strings.t("RESET")
	resetBtn.Parent = renameCard
	local rbCorner = Instance.new("UICorner")
	rbCorner.CornerRadius = UDim.new(0, 6)
	rbCorner.Parent = resetBtn

	local noteLbl = Instance.new("TextLabel")
	noteLbl.Position = UDim2.fromOffset(8, 56)
	noteLbl.Size = UDim2.new(1, -16, 0, 20)
	noteLbl.BackgroundTransparency = 1
	noteLbl.TextXAlignment = Enum.TextXAlignment.Left
	noteLbl.TextTruncate = Enum.TextTruncate.AtEnd
	noteLbl.Font = F.REGULAR
	noteLbl.TextColor3 = P.MUTED
	noteLbl.TextScaled = true
	noteLbl.Text = if customNames[vehicleId]
		then Strings.t("GARAGE_RENAME_NOTE_ACTIVE")
		else Strings.t("GARAGE_RENAME_NOTE_IDLE")
	noteLbl.Parent = renameCard
	local nlLim = Instance.new("UITextSizeConstraint")
	nlLim.MaxTextSize = 12
	nlLim.MinTextSize = UiKit.MIN_READABLE_TEXT
	nlLim.Parent = noteLbl

	applyBtn.Activated:Connect(function()
		local clean = GarageInspect.sanitizeName(nameBox.Text)
		if clean == "" then
			customNames[vehicleId] = nil
		else
			customNames[vehicleId] = clean
		end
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
			customNames
		)
	end)

	resetBtn.Activated:Connect(function()
		customNames[vehicleId] = nil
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
			customNames
		)
	end)

	local _ = panel -- keep strict reference clean
end

return GarageInspect
