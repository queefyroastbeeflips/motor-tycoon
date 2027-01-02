--!strict
-- HudBar: the bottom bar. Money in its own chip with smoothly stepped counter, fill meters for what you carry and
-- what the truck holds, and an animated XP/Tier progress indicator. Supports compact vs large HUD sizing. Display only.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local HudCountUp = require(script.Parent:WaitForChild("HudCountUp"))
local HudPolish = require(script.Parent:WaitForChild("HudPolish"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local HudBar = {}

local F = UiKit.FONTS

export type Load = { used: number, limit: number, note: string? }
export type State = {
	money: number?,
	carry: Load,
	truck: Load?,
	extra: string,
	totalEarned: number?,
	compact: boolean?,
}

local function round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function words(
	parent: Instance,
	font: Enum.Font,
	colour: Color3
): (TextLabel, UITextSizeConstraint)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -6, 1, -4)
	label.Position = UDim2.fromOffset(3, 2)
	label.Font = font
	label.TextColor3 = colour
	label.TextScaled = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextStrokeTransparency = 0.6
	label.Active = false
	label.Selectable = false
	label.ZIndex = 2 -- over the meter's fill
	label.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
	limit.Parent = label
	return label, limit
end

local function meterColour(pal: { [string]: Color3 }, load: Load): Color3
	local share = if load.limit > 0 then math.clamp(load.used / load.limit, 0, 1) else 0
	return if share >= 0.98 then pal.RED elseif share >= 0.75 then pal.AMBER else pal.GREEN
end

local function cell(parent: Instance): (Frame, Frame, TextLabel, UITextSizeConstraint)
	local pal = UiKit.PALETTE
	local box = Instance.new("Frame")
	box.BackgroundColor3 = pal.ROW
	box.BorderSizePixel = 0
	box.ClipsDescendants = true
	box.Parent = parent
	round(box, 7)
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = pal.GREEN
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = box
	round(fill, 7)
	local textLabel, textLimit = words(box, F.BOLD, pal.TEXT)
	return box, fill, textLabel, textLimit
end

local SMOOTH = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- Fills `frame` (sized and placed by the caller) and returns the function that refreshes it.
function HudBar.build(frame: Frame): (State) -> ()
	local pal = UiKit.PALETTE
	local destroyed = false
	local lastState: State? = nil
	local activeTweens: { [Instance]: Tween } = {}

	local function cancelTween(inst: Instance)
		local tw = activeTweens[inst]
		if tw then
			tw:Cancel()
			activeTweens[inst] = nil
		end
	end

	local function trackTween(inst: Instance, tw: Tween?)
		if tw then
			activeTweens[inst] = tw
		else
			activeTweens[inst] = nil
		end
	end

	local function meter(fill: Frame, label: TextLabel, name: string, load: Load)
		local currentPal = UiKit.PALETTE
		local share = if load.limit > 0 then math.clamp(load.used / load.limit, 0, 1) else 0
		local colour = meterColour(currentPal, load)
		local reduced = Motion.isReduced(Players.LocalPlayer)
		if share > 0 then
			fill.Visible = true
		end
		cancelTween(fill)
		-- Ease to the new level and colour instead of snapping, so loading a crate reads as a filling bar.
		local tw = Motion.tween(
			fill,
			SMOOTH,
			{ Size = UDim2.fromScale(share, 1), BackgroundColor3 = colour },
			{ player = Players.LocalPlayer }
		)
		trackTween(fill, tw)
		if share <= 0 then
			if reduced then
				fill.Visible = false
			else
				task.delay(0.36, function()
					if not destroyed and fill.Size.X.Scale <= 0.001 then
						fill.Visible = false
					end
				end)
			end
		end
		label.Text = string.format("%s %d/%d%s", name, load.used, load.limit, load.note or "")
	end

	frame.BackgroundColor3 = pal.INK
	frame.BackgroundTransparency = 0.1
	round(frame, 10)
	local edge = Instance.new("UIStroke")
	edge.Color = pal.GOLD
	edge.Transparency = 0.35
	edge.Thickness = 1.5
	edge.Parent = frame

	local mainRow = Instance.new("Frame")
	mainRow.Name = "MainRow"
	mainRow.BackgroundTransparency = 1
	mainRow.Position = UDim2.fromOffset(0, 0)
	mainRow.Size = UDim2.new(1, 0, 1, -4)
	mainRow.Parent = frame

	local money = Instance.new("Frame")
	money.Name = "MoneyChip"
	money.BackgroundTransparency = 1
	money.Position = UDim2.fromOffset(4, 4)
	money.Size = UDim2.new(0.24, -4, 1, -8)
	money.Parent = mainRow
	local moneyText, moneyLimit = words(money, F.TITLE, pal.GOLD)

	local moneyCount: HudCountUp.CountUpState? = nil

	local function floatDelta(change: number)
		local currentPal = UiKit.PALETTE
		local noteSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(16))
		local noteW = math.max(120, math.floor(120 * UiKit.textScale() + 0.5))
		local noteH = math.max(20, noteSize + 4)
		local note = Instance.new("TextLabel")
		note.BackgroundTransparency = 1
		note.AnchorPoint = Vector2.new(0, 1)
		note.Position = UDim2.fromOffset(8, -2)
		note.Size = UDim2.fromOffset(noteW, noteH)
		note.Font = F.TITLE
		note.TextSize = noteSize
		note.TextTruncate = Enum.TextTruncate.AtEnd
		note.TextXAlignment = Enum.TextXAlignment.Left
		note.TextColor3 = if change > 0 then currentPal.SUCCESS_TEXT else currentPal.ERROR
		note.TextStrokeTransparency = 0.5
		note.Active = false
		note.Selectable = false
		note.Text = (if change > 0 then "+" else "-") .. UiKit.money(math.abs(change))
		note.ZIndex = 3
		note.Parent = frame
		local rise = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Motion.tween(note, rise, {
			Position = UDim2.fromOffset(8, -22),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}, { player = Players.LocalPlayer, snapOnReduced = false })
		task.delay(1.2, function()
			note:Destroy()
		end)
	end

	local function setMoney(target: number)
		if moneyCount == nil then
			moneyCount = HudCountUp.new(target)
			moneyText.Text = UiKit.money(target)
			return
		end
		local count = moneyCount :: HudCountUp.CountUpState
		if target == count.targetValue then
			return
		end
		local currentPal = UiKit.PALETTE
		local change = target - count.targetValue
		HudCountUp.setTarget(count, target, Motion.isReduced())
		moneyText.Text = UiKit.money(math.floor(count.currentValue + 0.5))
		cancelTween(moneyText)
		moneyText.TextColor3 = if change > 0 then currentPal.SUCCESS_TEXT else currentPal.ERROR
		local tw = Motion.tween(
			moneyText,
			TweenInfo.new(0.8),
			{ TextColor3 = currentPal.GOLD },
			{ player = Players.LocalPlayer }
		)
		trackTween(moneyText, tw)
		-- Tiny changes (a coin or two) only tint the chip.
		if math.abs(change) >= 5 then
			floatDelta(change)
		end
	end

	local carry, carryFill, carryText, carryLimit = cell(mainRow)
	local truck, truckFill, truckText, truckLimit = cell(mainRow)

	-- XP / Tier progress bar along the bottom of the HUD bar.
	local xpBox = Instance.new("Frame")
	xpBox.Name = "TierProgress"
	xpBox.BackgroundColor3 = pal.TRACK
	xpBox.BorderSizePixel = 0
	xpBox.ClipsDescendants = true
	xpBox.Position = UDim2.new(0, 4, 1, -5)
	xpBox.Size = UDim2.new(1, -8, 0, 3)
	xpBox.Parent = frame
	round(xpBox, 5)

	local xpFill = Instance.new("Frame")
	xpFill.Name = "Fill"
	xpFill.BorderSizePixel = 0
	xpFill.BackgroundColor3 = pal.BLUE
	xpFill.Size = UDim2.fromScale(0, 1)
	xpFill.Visible = false
	xpFill.Parent = xpBox
	round(xpFill, 5)

	local xpLabel = Instance.new("TextLabel")
	xpLabel.Name = "Label"
	xpLabel.BackgroundTransparency = 1
	xpLabel.Size = UDim2.new(1, -12, 1, 0)
	xpLabel.Position = UDim2.fromOffset(6, 0)
	xpLabel.Font = F.BOLD
	xpLabel.TextColor3 = pal.TEXT
	xpLabel.TextStrokeTransparency = 0.55
	xpLabel.TextScaled = true
	xpLabel.TextTruncate = Enum.TextTruncate.AtEnd
	xpLabel.Active = false
	xpLabel.Selectable = false
	xpLabel.ZIndex = 2
	xpLabel.Visible = false
	xpLabel.Parent = xpBox
	local xpLimit = Instance.new("UITextSizeConstraint")
	xpLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
	xpLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	xpLimit.Parent = xpLabel

	local xpCount = HudCountUp.new(0)

	local stepper = RunService.Heartbeat:Connect(function(dt: number)
		if destroyed or not frame.Parent then
			return
		end
		local activeMoney = moneyCount
		if activeMoney ~= nil and activeMoney.active then
			local steppedMoney = HudCountUp.step(activeMoney, dt, Motion.isReduced())
			moneyText.Text = UiKit.money(math.floor(steppedMoney + 0.5))
		end
		if xpCount.active then
			local steppedXp = math.clamp(HudCountUp.step(xpCount, dt, Motion.isReduced()), 0, 1)
			xpFill.Size = UDim2.fromScale(steppedXp, 1)
			xpFill.Visible = steppedXp > 0.001
		end
	end)

	local extraMinH = math.max(22, UiKit.fontSize(14) + 6)
	local extra = Instance.new("TextLabel")
	extra.Name = "Extra"
	extra.AnchorPoint = Vector2.new(0.5, 1)
	extra.Position = UDim2.new(0.5, 0, 0, -4)
	extra.Size = UDim2.new(1, 0, 0, extraMinH)
	extra.AutomaticSize = Enum.AutomaticSize.Y
	extra.BackgroundColor3 = pal.INK
	extra.BackgroundTransparency = 0.2
	extra.Font = F.BODY
	extra.TextColor3 = pal.TEXT
	extra.TextScaled = true
	extra.TextWrapped = true
	extra.TextTruncate = Enum.TextTruncate.AtEnd
	extra.Active = false
	extra.Selectable = false
	extra.Visible = false
	extra.Parent = frame
	round(extra, 7)
	local extraPad = Instance.new("UIPadding")
	extraPad.PaddingLeft = UDim.new(0, 6)
	extraPad.PaddingRight = UDim.new(0, 6)
	extraPad.PaddingTop = UDim.new(0, 2)
	extraPad.PaddingBottom = UDim.new(0, 2)
	extraPad.Parent = extra
	local extraSizeLimit = Instance.new("UISizeConstraint")
	extraSizeLimit.MinSize = Vector2.new(0, extraMinH)
	extraSizeLimit.MaxSize = Vector2.new(math.huge, 50)
	extraSizeLimit.Parent = extra
	local extraLimit = Instance.new("UITextSizeConstraint")
	extraLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	extraLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
	extraLimit.Parent = extra

	local function applyRowHeights(isCompact: boolean)
		if isCompact then
			mainRow.Size = UDim2.new(1, 0, 1, -4)
			xpBox.Position = UDim2.new(0, 4, 1, -5)
			xpBox.Size = UDim2.new(1, -8, 0, 3)
			xpLabel.Visible = false
		else
			local xpRowH = math.clamp(UiKit.fontSize(14) + 2, 18, 22)
			mainRow.Size = UDim2.new(1, 0, 1, -(xpRowH + 6))
			xpBox.Position = UDim2.new(0, 4, 1, -(xpRowH + 4))
			xpBox.Size = UDim2.new(1, -8, 0, xpRowH)
			xpLabel.Visible = true
		end
	end

	local function applyTextScale()
		local wordMax = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
		local bodyMax = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(14))
		for _, lim in { moneyLimit, carryLimit, truckLimit } do
			lim.MinTextSize = UiKit.MIN_BODY_TEXT
			lim.MaxTextSize = wordMax
		end
		moneyText.TextSize = wordMax
		carryText.TextSize = wordMax
		truckText.TextSize = wordMax
		xpLabel.TextSize = bodyMax
		extra.TextSize = bodyMax
		xpLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		xpLimit.MaxTextSize = bodyMax
		extraLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		extraLimit.MaxTextSize = bodyMax
		local minH = math.max(22, bodyMax + 6)
		extraSizeLimit.MinSize = Vector2.new(0, minH)
		extra.Size = UDim2.new(1, 0, 0, minH)
		if lastState ~= nil then
			local isCompact = if lastState.compact ~= nil
				then lastState.compact
				else (frame.Size.Y.Offset > 0 and frame.Size.Y.Offset < 50)
			applyRowHeights(isCompact)
		end
	end

	local prefConn = GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(function()
		if not destroyed then
			applyTextScale()
		end
	end)
	applyTextScale()

	local function applyPalette()
		local currentPal = UiKit.PALETTE
		frame.BackgroundColor3 = currentPal.INK
		edge.Color = currentPal.GOLD
		cancelTween(moneyText)
		moneyText.TextColor3 = currentPal.GOLD
		carry.BackgroundColor3 = currentPal.ROW
		carryText.TextColor3 = currentPal.TEXT
		truck.BackgroundColor3 = currentPal.ROW
		truckText.TextColor3 = currentPal.TEXT
		xpBox.BackgroundColor3 = currentPal.TRACK
		xpLabel.TextColor3 = currentPal.TEXT
		extra.BackgroundColor3 = currentPal.INK
		extra.TextColor3 = currentPal.TEXT

		if lastState ~= nil then
			cancelTween(carryFill)
			carryFill.BackgroundColor3 = meterColour(currentPal, lastState.carry)
			cancelTween(truckFill)
			if lastState.truck ~= nil then
				truckFill.BackgroundColor3 = meterColour(currentPal, lastState.truck)
			else
				truckFill.BackgroundColor3 = currentPal.GREEN
			end
			local tp = HudPolish.tierProgress(lastState.totalEarned or 0)
			xpFill.BackgroundColor3 = if tp.isMax or tp.ratio >= 0.85
				then currentPal.GOLD
				else currentPal.BLUE
		else
			cancelTween(carryFill)
			carryFill.BackgroundColor3 = currentPal.GREEN
			cancelTween(truckFill)
			truckFill.BackgroundColor3 = currentPal.GREEN
			xpFill.BackgroundColor3 = currentPal.BLUE
		end
	end

	local function onReducedMotion()
		if destroyed or not Motion.isReduced(Players.LocalPlayer) then
			return
		end
		local currentPal = UiKit.PALETTE
		cancelTween(moneyText)
		moneyText.TextColor3 = currentPal.GOLD
		local activeMoney = moneyCount
		if activeMoney ~= nil then
			HudCountUp.setTarget(activeMoney, activeMoney.targetValue, true)
			moneyText.Text = UiKit.money(math.floor(activeMoney.currentValue + 0.5))
		end
		HudCountUp.setTarget(xpCount, xpCount.targetValue, true)
		local shownXp = math.clamp(xpCount.currentValue, 0, 1)
		xpFill.Size = UDim2.fromScale(shownXp, 1)
		xpFill.Visible = shownXp > 0.001
		if lastState ~= nil then
			local carryShare = if lastState.carry.limit > 0
				then math.clamp(lastState.carry.used / lastState.carry.limit, 0, 1)
				else 0
			cancelTween(carryFill)
			carryFill.Size = UDim2.fromScale(carryShare, 1)
			carryFill.BackgroundColor3 = meterColour(currentPal, lastState.carry)
			carryFill.Visible = carryShare > 0
			cancelTween(truckFill)
			if lastState.truck ~= nil then
				local truckShare = if lastState.truck.limit > 0
					then math.clamp(lastState.truck.used / lastState.truck.limit, 0, 1)
					else 0
				truckFill.Size = UDim2.fromScale(truckShare, 1)
				truckFill.BackgroundColor3 = meterColour(currentPal, lastState.truck)
				truckFill.Visible = truckShare > 0
			end
		end
	end

	local lp = Players.LocalPlayer
	local rmPrefConn = GuiService:GetPropertyChangedSignal("ReducedMotionEnabled")
		:Connect(onReducedMotion)
	local rmAttrConn = if lp
		then lp:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(onReducedMotion)
		else nil
	local rmLegacyConn = if lp
		then lp:GetAttributeChangedSignal("ReducedMotion"):Connect(onReducedMotion)
		else nil

	applyPalette()
	UiKit.onPaletteChanged(function()
		if destroyed then
			return
		end
		applyPalette()
	end)

	frame.Destroying:Connect(function()
		destroyed = true
		stepper:Disconnect()
		prefConn:Disconnect()
		rmPrefConn:Disconnect()
		if rmAttrConn then
			rmAttrConn:Disconnect()
		end
		if rmLegacyConn then
			rmLegacyConn:Disconnect()
		end
		for _, tw in activeTweens do
			tw:Cancel()
		end
		table.clear(activeTweens)
	end)

	return function(state: State)
		lastState = state
		local palNow = UiKit.PALETTE
		local isCompact = if state.compact ~= nil
			then state.compact
			else (frame.Size.Y.Offset > 0 and frame.Size.Y.Offset < 50)

		applyRowHeights(isCompact)

		money.Visible = state.money ~= nil
		if state.money then
			setMoney(state.money)
		else
			moneyCount = nil
			moneyText.Text = ""
		end

		local hasTruck = state.truck ~= nil
		carry.Position = UDim2.new(0.24, 4, 0, 4)
		carry.Size = UDim2.new(if hasTruck then 0.31 else 0.76, -8, 1, -8)
		truck.Visible = hasTruck
		truck.Position = UDim2.new(0.55, 0, 0, 4)
		truck.Size = UDim2.new(0.45, -4, 1, -8)
		meter(carryFill, carryText, Strings.t("HUD_CARRY"), state.carry)
		if state.truck then
			meter(truckFill, truckText, Strings.t("HUD_TRUCK"), state.truck)
		end

		local tp = HudPolish.tierProgress(state.totalEarned or 0)
		local snapXp = Motion.isReduced()
			or (xpCount.currentValue == 0 and tp.ratio > 0 and state.totalEarned == nil)
		HudCountUp.setTarget(xpCount, tp.ratio, snapXp)
		local shownXp = math.clamp(xpCount.currentValue, 0, 1)
		xpFill.Size = UDim2.fromScale(shownXp, 1)
		xpFill.BackgroundColor3 = if tp.isMax or tp.ratio >= 0.85 then palNow.GOLD else palNow.BLUE
		if tp.isMax then
			xpLabel.Text = Strings.fmt("HUD_XP_MAX_FMT", tp.tier)
		else
			xpLabel.Text = Strings.fmt(
				"HUD_XP_FMT",
				tp.tier,
				UiKit.money(tp.current),
				UiKit.money(tp.nextTarget or 0)
			)
		end
		xpFill.Visible = shownXp > 0.001 or tp.ratio > 0

		extra.Visible = state.extra ~= ""
		extra.Text = state.extra
	end
end

return HudBar
