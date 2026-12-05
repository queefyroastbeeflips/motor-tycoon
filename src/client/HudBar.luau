--!strict
-- HudBar: the bottom bar. Money in its own chip, then fill meters for what you carry and what the truck holds, so
-- "nearly full" is seen without reading. A short line above it takes weather, rush and detector notes. Display only.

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

local function meter(fill: Frame, label: TextLabel, name: string, load: Load)
	local share = if load.limit > 0 then math.clamp(load.used / load.limit, 0, 1) else 0
	fill.Visible = share > 0
	fill.Size = UDim2.fromScale(share, 1)
	fill.BackgroundColor3 = if share >= 0.98 then FULL elseif share >= 0.75 then NEARLY else ROOM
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
		money.Visible = state.money ~= nil
		moneyText.Text = if state.money then "$" .. commas(state.money) else ""
		local hasTruck = state.truck ~= nil
		carry.Position = UDim2.new(0.24, 4, 0, 4)
		carry.Size = UDim2.new(if hasTruck then 0.31 else 0.76, -8, 1, -8)
		truck.Visible = hasTruck
		truck.Position = UDim2.new(0.55, 0, 0, 4)
		truck.Size = UDim2.new(0.45, -4, 1, -8)
		meter(carryFill, carryText, "Carry", state.carry)
		if state.truck then
			meter(truckFill, truckText, "Truck", state.truck)
		end
		extra.Visible = state.extra ~= ""
		extra.Text = state.extra
	end
end

return HudBar
