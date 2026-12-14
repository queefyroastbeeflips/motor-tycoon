--!strict
-- HudBar: Sleek bottom-center glass HUD pill.
-- Shows cash with animated delta float, backpack cargo meter, truck-bed meter, and a clean status pill above.

local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local HudBar = {}

local GOLD = UiTheme.COLOR.Amber
local ROOM = UiTheme.COLOR.Primary
local NEARLY = UiTheme.COLOR.Warning
local FULL = UiTheme.COLOR.Danger

export type Load = { used: number, limit: number, inReach: boolean? }
export type State = { money: number?, carry: Load, truck: Load?, extra: string, saveStatus: string? }

local function words(parent: Instance, font: Enum.Font, colour: Color3, maxSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font
	label.TextColor3 = colour
	label.TextScaled = true
	label.TextStrokeTransparency = 0.72
	label.ZIndex = 3
	UiTheme.markStyled(label)
	label.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = maxSize
	limit.Parent = label
	return label
end

local function meterCell(parent: Instance, iconKey: string, fallbackGlyph: string, accentColor: Color3): (Frame, Frame, TextLabel)
	local cell = Instance.new("Frame")
	cell.BackgroundTransparency = 1
	cell.BorderSizePixel = 0
	UiTheme.markStyled(cell)
	cell.Parent = parent

	local icon = UiTheme.icon(cell, iconKey, fallbackGlyph, 20, accentColor)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 4, 0.5, 1)
	icon.ZIndex = 3

	local text = words(cell, UiTheme.FONT.Heading, UiTheme.COLOR.TextPrimary, 14)
	text.Position = UDim2.fromOffset(28, 4)
	text.Size = UDim2.new(1, -32, 0, 17)
	text.TextXAlignment = Enum.TextXAlignment.Left

	local track = Instance.new("Frame")
	track.Name = "Track"
	track.BackgroundColor3 = UiTheme.COLOR.TrackBg
	track.BorderSizePixel = 0
	track.ClipsDescendants = true
	track.Position = UDim2.new(0, 28, 1, -12)
	track.Size = UDim2.new(1, -34, 0, 7)
	UiTheme.markStyled(track)
	UiTheme.corner(track, 4)
	track.Parent = cell

	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = ROOM
	UiTheme.markStyled(fill)
	UiTheme.corner(fill, 4)
	fill.Parent = track

	return cell, fill, text
end

local function commas(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

local SMOOTH = TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SNAP = TweenInfo.new(0)

local function updateMeter(fill: Frame, label: TextLabel, text: string, load: Load, reduced: boolean)
	local share = if load.limit > 0 then math.clamp(load.used / load.limit, 0, 1) else 0
	local colour = if share >= 0.98 then FULL elseif share >= 0.75 then NEARLY else ROOM
	if fill:GetAttribute("LoadShare") ~= share then
		fill:SetAttribute("LoadShare", share)
		if share > 0 then
			fill.Visible = true
		end
		TweenService:Create(
			fill,
			if reduced then SNAP else SMOOTH,
			{ Size = UDim2.fromScale(share, 1), BackgroundColor3 = colour }
		):Play()
		if share <= 0 then
			task.delay(0.34, function()
				if fill:GetAttribute("LoadShare") == 0 then
					fill.Visible = false
				end
			end)
		end
	end
	label.Text = text
end

function HudBar.build(frame: Frame): (State) -> ()
	UiTheme.stylePanel(frame, { accent = true, radius = 14, transparency = 0.08 })
	-- Allow floating "+$150" notes and the Extra pill above the bar without clipping them.
	frame.ClipsDescendants = false
	local topBar = frame:FindFirstChild("AccentTopBar")
	if topBar and topBar:IsA("Frame") then
		topBar.Position = UDim2.fromOffset(12, 0)
		topBar.Size = UDim2.new(1, -24, 0, 3)
		UiTheme.corner(topBar, 2)
	end

	-- Cash chip on left
	local money = Instance.new("Frame")
	money.Name = "MoneyChip"
	money.BackgroundTransparency = 1
	money.Position = UDim2.fromOffset(8, 4)
	money.Size = UDim2.new(0.26, -8, 1, -8)
	UiTheme.markStyled(money)
	money.Parent = frame

	local coinIcon = UiTheme.icon(money, "Coin", "$", 22, GOLD)
	coinIcon.AnchorPoint = Vector2.new(0, 0.5)
	coinIcon.Position = UDim2.new(0, 2, 0.5, 1)

	local moneyText = words(money, UiTheme.FONT.Display, GOLD, 19)
	moneyText.Position = UDim2.fromOffset(26, 2)
	moneyText.Size = UDim2.new(1, -28, 1, -4)
	moneyText.TextXAlignment = Enum.TextXAlignment.Left

	local div1 = UiTheme.divider(frame, "DivMoney")
	div1.AnchorPoint = Vector2.new(0, 0.5)
	div1.Position = UDim2.new(0.26, 0, 0.5, 1)
	div1.Size = UDim2.new(0, 1, 0.56, 0)

	local div2 = UiTheme.divider(frame, "DivTruck")
	div2.AnchorPoint = Vector2.new(0, 0.5)
	div2.Position = UDim2.new(0.58, 0, 0.5, 1)
	div2.Size = UDim2.new(0, 1, 0.56, 0)

	local shown: number? = nil
	local moneyAnimation: Tween? = nil
	local counter = Instance.new("NumberValue")
	counter.Parent = frame
	counter.Changed:Connect(function(value: number)
		moneyText.Text = "$" .. commas(value)
	end)

	local function floatDelta(change: number)
		local note = Instance.new("TextLabel")
		note.BackgroundTransparency = 1
		note.AnchorPoint = Vector2.new(0, 1)
		note.Position = UDim2.fromOffset(12, -4)
		note.Size = UDim2.fromOffset(130, 20)
		note.Font = UiTheme.FONT.Display
		note.TextSize = 15
		note.TextXAlignment = Enum.TextXAlignment.Left
		note.TextColor3 = if change > 0 then Color3.fromRGB(116, 238, 152) else Color3.fromRGB(255, 118, 112)
		note.TextStrokeTransparency = 0.55
		note.Text = (if change > 0 then "+$" else "-$") .. commas(math.abs(change))
		note.ZIndex = 5
		UiTheme.markStyled(note)
		note.Parent = frame
		local rise = TweenInfo.new(1.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(note, rise, {
			Position = UDim2.fromOffset(12, -26),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(1.15, function()
			note:Destroy()
		end)
	end

	local function setMoney(target: number, reduced: boolean)
		if shown == nil then
			shown = target
			counter.Value = target
			moneyText.Text = "$" .. commas(target)
			return
		end
		if target == shown then
			return
		end
		local change = target - shown
		shown = target
		if moneyAnimation then
			moneyAnimation:Cancel()
			moneyAnimation = nil
		end
		if reduced then
			counter.Value = target
			moneyText.TextColor3 = GOLD
			return
		end
		local span = math.clamp(math.abs(change) / 400, 0.28, 0.85)
		local animation = TweenService:Create(counter, TweenInfo.new(span, Enum.EasingStyle.Quad), { Value = target })
		moneyAnimation = animation
		animation:Play()
		moneyText.TextColor3 = if change > 0
			then Color3.fromRGB(148, 246, 174)
			else Color3.fromRGB(255, 124, 116)
		TweenService:Create(moneyText, TweenInfo.new(0.75), { TextColor3 = GOLD }):Play()
		if math.abs(change) >= 5 then
			floatDelta(change)
		end
	end

	local carry, carryFill, carryText = meterCell(frame, "Backpack", "B", ROOM)
	local truck, truckFill, truckText = meterCell(frame, "Truck", "T", UiTheme.COLOR.TextSecondary)
	truckText.TextWrapped = false

	local saveText = words(frame, UiTheme.FONT.Heading, GOLD, 16)
	saveText.Name = "SaveStatus"
	saveText.Position = UDim2.fromOffset(10, 4)
	saveText.Size = UDim2.new(1, -20, 1, -8)
	saveText.TextWrapped = true
	saveText.Visible = false

	local extra = Instance.new("TextLabel")
	extra.Name = "Extra"
	extra.AnchorPoint = Vector2.new(0.5, 1)
	extra.Position = UDim2.new(0.5, 0, 0, -6)
	extra.Size = UDim2.new(0.92, 0, 0, 24)
	extra.BackgroundColor3 = UiTheme.COLOR.PanelBg
	extra.BackgroundTransparency = 0.14
	extra.Font = UiTheme.FONT.Body
	extra.TextColor3 = UiTheme.COLOR.TextPrimary
	extra.TextScaled = true
	extra.Visible = false
	UiTheme.markStyled(extra)
	UiTheme.corner(extra, 8)
	UiTheme.stroke(extra, UiTheme.COLOR.BorderSubtle, 1, 0.58)
	local extraLimit = Instance.new("UITextSizeConstraint")
	extraLimit.MaxTextSize = 14
	extraLimit.Parent = extra
	extra.Parent = frame

	return function(state: State)
		local waiting = state.saveStatus ~= nil
		saveText.Visible = waiting
		saveText.Text = state.saveStatus or ""
		money.Visible = not waiting and state.money ~= nil
		div1.Visible = money.Visible
		carry.Visible = not waiting
		truck.Visible = not waiting and state.truck ~= nil
		div2.Visible = truck.Visible
		extra.Visible = not waiting and state.extra ~= ""
		if waiting then
			if moneyAnimation then
				moneyAnimation:Cancel()
				moneyAnimation = nil
			end
			shown = nil
			moneyText.Text = ""
			moneyText.TextColor3 = GOLD
			return
		end

		local reduced = UiKit.reducedMotion()
		if state.money then
			setMoney(state.money, reduced)
		else
			shown = nil
			moneyText.Text = ""
		end

		local hasTruck = state.truck ~= nil
		local compact = frame.AbsoluteSize.X < 360
		local left = if state.money then 0.26 else 0.02
		div1.Position = UDim2.new(left, 0, 0.5, 1)
		carry.Position = UDim2.new(left, 6, 0, 4)
		carry.Size = UDim2.new((if hasTruck then 0.58 else 0.98) - left, -10, 1, -8)
		truck.Position = UDim2.new(0.58, 6, 0, 4)
		truck.Size = UDim2.new(0.40, -6, 1, -8)

		local bag = state.carry
		local bagText = string.format("%s %d/%d", if compact then "Bag" else "CARGO:", bag.used, bag.limit)
		updateMeter(carryFill, carryText, bagText, bag, reduced)

		local load = state.truck
		if load then
			local reach = if not load.inReach then "" elseif compact then " •" else " • IN REACH"
			local loadText = string.format("%s %d/%d%s", if compact then "Truck" else "TRUCK:", load.used, load.limit, reach)
			updateMeter(truckFill, truckText, loadText, load, reduced)
		end
		extra.Text = state.extra
	end
end

return HudBar
