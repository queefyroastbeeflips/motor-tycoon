--!strict
-- HudBar: the bottom bar. Money in its own chip, then fill meters for what you carry and what the truck holds, so
-- "nearly full" is seen without reading. A short line above it takes weather, rush and detector notes. Display only.

local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local HudBar = {}

local INK = Color3.fromRGB(24, 28, 36)
local TRACK = Color3.fromRGB(48, 54, 68)
local GOLD = Color3.fromRGB(255, 205, 60)
local ROOM = Color3.fromRGB(62, 140, 92)
local NEARLY = Color3.fromRGB(205, 140, 40)
local FULL = Color3.fromRGB(190, 70, 60)

export type Load = { used: number, limit: number, note: string? }
export type State = { money: number?, carry: Load, truck: Load?, extra: string }

local function round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function words(parent: Instance, font: Enum.Font, colour: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -10, 1, -6)
	label.Position = UDim2.fromOffset(5, 3)
	label.Font = font
	label.TextColor3 = colour
	label.TextScaled = true
	label.TextStrokeTransparency = 0.6
	label.ZIndex = 2 -- over the meter's fill
	label.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 18
	limit.Parent = label
	return label
end

local function cell(parent: Instance): (Frame, Frame, TextLabel)
	local box = Instance.new("Frame")
	box.BackgroundColor3 = TRACK
	box.BorderSizePixel = 0
	box.ClipsDescendants = true
	box.Parent = parent
	round(box, 7)
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Size = UDim2.fromScale(0, 1)
	fill.Parent = box
	round(fill, 7)
	return box, fill, words(box, Enum.Font.GothamBold, Color3.new(1, 1, 1))
end

local function commas(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(-?%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

local SMOOTH = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SNAP = TweenInfo.new(0)

local function meter(fill: Frame, label: TextLabel, name: string, load: Load, reduced: boolean)
	local share = if load.limit > 0 then math.clamp(load.used / load.limit, 0, 1) else 0
	local colour = if share >= 0.98 then FULL elseif share >= 0.75 then NEARLY else ROOM
	-- The HUD refreshes for timers even when cargo is unchanged. Only animate a changed fill.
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
			task.delay(0.36, function()
				if fill:GetAttribute("LoadShare") == 0 then
					fill.Visible = false
				end
			end)
		end
	end
	label.Text = string.format("%s %d/%d%s", name, load.used, load.limit, load.note or "")
end

-- Fills `frame` (sized and placed by the caller) and returns the function that refreshes it.
function HudBar.build(frame: Frame): (State) -> ()
	frame.BackgroundColor3 = INK
	frame.BackgroundTransparency = 0.1
	round(frame, 10)
	local edge = Instance.new("UIStroke")
	edge.Color = GOLD
	edge.Transparency = 0.35
	edge.Thickness = 1.5
	edge.Parent = frame

	local money = Instance.new("Frame")
	money.BackgroundTransparency = 1
	money.Position = UDim2.fromOffset(4, 4)
	money.Size = UDim2.new(0.24, -4, 1, -8)
	money.Parent = frame
	local moneyText = words(money, Enum.Font.GothamBlack, GOLD)

	-- Money eases up or down to its new value and flashes green (gain) or red (loss); the change floats off the chip.
	local shown: number? = nil
	local counter = Instance.new("NumberValue")
	counter.Parent = frame
	counter.Changed:Connect(function(value: number)
		moneyText.Text = "$" .. commas(value)
	end)
	local function floatDelta(change: number)
		local note = Instance.new("TextLabel")
		note.BackgroundTransparency = 1
		note.AnchorPoint = Vector2.new(0, 1)
		note.Position = UDim2.fromOffset(8, -2)
		note.Size = UDim2.fromOffset(120, 20)
		note.Font = Enum.Font.GothamBlack
		note.TextSize = 16
		note.TextXAlignment = Enum.TextXAlignment.Left
		note.TextColor3 = if change > 0 then Color3.fromRGB(110, 230, 140) else FULL
		note.TextStrokeTransparency = 0.5
		note.Text = (if change > 0 then "+$" else "-$") .. commas(math.abs(change))
		note.ZIndex = 3
		note.Parent = frame
		local rise = TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(note, rise, {
			Position = UDim2.fromOffset(8, -22),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(1.2, function()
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
		if reduced then
			TweenService:Create(counter, SNAP, { Value = target }):Play()
			moneyText.TextColor3 = GOLD
			return
		end
		local span = math.clamp(math.abs(change) / 400, 0.3, 0.9)
		TweenService:Create(counter, TweenInfo.new(span, Enum.EasingStyle.Quad), { Value = target })
			:Play()
		moneyText.TextColor3 = if change > 0
			then Color3.fromRGB(150, 245, 170)
			else Color3.fromRGB(255, 120, 110)
		TweenService:Create(moneyText, TweenInfo.new(0.8), { TextColor3 = GOLD }):Play()
		-- Tiny changes (a coin or two) only tint the chip.
		if math.abs(change) >= 5 then
			floatDelta(change)
		end
	end

	local carry, carryFill, carryText = cell(frame)
	local truck, truckFill, truckText = cell(frame)

	local extra = Instance.new("TextLabel")
	extra.Name = "Extra"
	extra.AnchorPoint = Vector2.new(0.5, 1)
	extra.Position = UDim2.new(0.5, 0, 0, -4)
	extra.Size = UDim2.new(1, 0, 0, 22)
	extra.BackgroundColor3 = INK
	extra.BackgroundTransparency = 0.2
	extra.Font = Enum.Font.GothamMedium
	extra.TextColor3 = Color3.new(1, 1, 1)
	extra.TextScaled = true
	extra.Visible = false
	extra.Parent = frame
	round(extra, 7)

	return function(state: State)
		local reduced = UiKit.reducedMotion()
		money.Visible = state.money ~= nil
		if state.money then
			setMoney(state.money, reduced)
		else
			shown = nil
			moneyText.Text = ""
		end
		local hasTruck = state.truck ~= nil
		carry.Position = UDim2.new(0.24, 4, 0, 4)
		carry.Size = UDim2.new(if hasTruck then 0.31 else 0.76, -8, 1, -8)
		truck.Visible = hasTruck
		truck.Position = UDim2.new(0.55, 0, 0, 4)
		truck.Size = UDim2.new(0.45, -4, 1, -8)
		meter(carryFill, carryText, "Carry", state.carry, reduced)
		if state.truck then
			meter(truckFill, truckText, "Truck", state.truck, reduced)
		end
		extra.Visible = state.extra ~= ""
		extra.Text = state.extra
	end
end

return HudBar
