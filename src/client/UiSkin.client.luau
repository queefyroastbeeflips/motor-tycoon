--!strict
-- UiSkin: one look for every panel and button the game makes (rounded corners, a soft edge, a gentle gradient,
-- capped button text and press feedback). It only adds decoration; positions, sizes and colours stay as built.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local Motion = require(script.Parent:WaitForChild("Motion"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local FONTS = UiKit.FONTS
local TYPE_SCALE = UiKit.TYPE_SCALE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local SKIP_GUIS = { TouchGui = true, Freecam = true, Chat = true, BubbleChat = true }
local QUICK = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local trackedScales: { [UIScale]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
local trackedConstraints: { [UITextSizeConstraint]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function refreshTextLimits()
	local maxSize = UiKit.fontSize(TYPE_SCALE.TITLE)
	for limit in trackedConstraints do
		if limit.Parent then
			limit.MaxTextSize = maxSize
		else
			trackedConstraints[limit] = nil
		end
	end
end

local function cleanupReducedMotion()
	if not Motion.isReduced(player) then
		return
	end
	for scale, resetFn in trackedScales do
		if scale.Parent then
			resetFn()
		else
			trackedScales[scale] = nil
		end
	end
end

GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(refreshTextLimits)
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(cleanupReducedMotion)
player:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(cleanupReducedMotion)

local function has(object: Instance, class: string): boolean
	return object:FindFirstChildOfClass(class) ~= nil
end

local function corner(object: GuiObject, radius: number)
	if not has(object, "UICorner") then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = object
	end
end

local function edge(object: GuiObject, transparency: number, thickness: number)
	if not has(object, "UIStroke") then
		local s = Instance.new("UIStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Color = UiKit.PALETTE.TEXT
		s.Transparency = transparency
		s.Thickness = thickness
		s.Parent = object
	end
end

local function sheen(object: GuiObject, bottom: number)
	if not has(object, "UIGradient") then
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		local shade = bottom / 255
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(shade, shade, shade))
		g.Parent = object
	end
end

local function press(button: GuiButton)
	if has(button, "UIScale") then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local active: Tween? = nil
	local function snapReset()
		if active then
			active:Cancel()
			active = nil
		end
		Motion.cancel(scale)
		scale.Scale = 1
	end
	trackedScales[scale] = snapReset
	local function to(value: number)
		if active then
			active:Cancel()
			active = nil
		end
		if Motion.isReduced(player) then
			Motion.cancel(scale)
			scale.Scale = 1
			return
		end
		local tween = Motion.tween(scale, QUICK, { Scale = value }, { player = player })
		active = tween
	end
	button.MouseEnter:Connect(function()
		to(1.04)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.94)
	end)
	button.MouseButton1Up:Connect(function()
		to(1)
	end)
end

-- Panels that sit straight on a ScreenGui pop open (a short grow from 92%) instead of appearing in one frame.
local POP = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function pop(panel: GuiObject)
	if has(panel, "UIScale") then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Name = "PanelPop"
	scale.Parent = panel
	local active: Tween? = nil
	local function snapReset()
		if active then
			active:Cancel()
			active = nil
		end
		Motion.cancel(scale)
		scale.Scale = 1
	end
	trackedScales[scale] = snapReset
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if active then
			active:Cancel()
			active = nil
		end
		if panel.Visible then
			if Motion.isReduced(player) then
				Motion.cancel(scale)
				scale.Scale = 1
				return
			end
			scale.Scale = 0.92
			local tween = Motion.tween(scale, POP, { Scale = 1 }, { player = player })
			active = tween
		end
	end)
end

local function skin(object: Instance)
	if not object:IsA("GuiObject") or object.BackgroundTransparency > 0.85 then
		return
	end
	local size = object.Size
	-- Thin bars, dots and full-screen shades are left alone.
	local thin = (size.Y.Scale == 0 and size.Y.Offset < 20)
		or (size.X.Scale == 0 and size.X.Offset < 20)
	local shade = size.X.Scale >= 1 and size.Y.Scale >= 1
	if thin or shade then
		return
	end
	if object:IsA("TextButton") or object:IsA("ImageButton") then
		corner(object, 10)
		edge(object, 0.75, 1.5)
		sheen(object, 200)
		press(object)
		if object:IsA("TextButton") then
			if object.Font == FONTS.REGULAR or object.Font == Enum.Font.SourceSans then
				object.Font = FONTS.BOLD
			end
			if object.TextScaled and not has(object, "UITextSizeConstraint") then
				local limit = Instance.new("UITextSizeConstraint")
				limit.Name = "UiSkinTextLimit"
				limit.MaxTextSize = UiKit.fontSize(TYPE_SCALE.TITLE)
				limit.Parent = object
				trackedConstraints[limit] = true
			end
		end
	elseif object:IsA("TextLabel") or object:IsA("TextBox") then
		if (object :: any).Font == Enum.Font.SourceSans then
			(object :: any).Font = FONTS.BODY
		end
		corner(object, 8)
		if object.BackgroundTransparency < 0.6 then
			edge(object, 0.86, 1)
		end
	elseif object:IsA("Frame") or object:IsA("ScrollingFrame") then
		corner(object, 12)
		-- Only real panels get the edge; rows inside them stay quiet.
		if size.Y.Scale > 0.3 or size.Y.Offset >= 120 then
			edge(object, 0.8, 1.5)
			sheen(object, 215)
			if object.Parent and object.Parent:IsA("ScreenGui") and object:IsA("Frame") then
				pop(object)
			end
		end
	end
end

local function watch(gui: Instance)
	if not gui:IsA("ScreenGui") or SKIP_GUIS[gui.Name] then
		return
	end
	local function later(object: Instance)
		-- Let the code that made it finish setting its size and colour.
		task.defer(skin, object)
	end
	for _, object in gui:GetDescendants() do
		later(object)
	end
	gui.DescendantAdded:Connect(later)
end

playerGui.ChildAdded:Connect(watch)
for _, gui in playerGui:GetChildren() do
	watch(gui)
end

local BG_KEYS = {
	"INK",
	"CARD",
	"ROW",
	"ROW_ALT",
	"ROW_ACTIVE",
	"TRACK",
	"GOLD",
	"GREEN",
	"BLUE",
	"AMBER",
	"RED",
}

local FG_KEYS = {
	"TEXT",
	"MUTED",
	"GOLD",
	"ON_GOLD",
	"ERROR",
	"SUCCESS_TEXT",
	"INFO_TEXT",
	"WARN_TEXT",
}

local STROKE_KEYS = {
	"GOLD",
	"GREEN",
	"RED",
	"BLUE",
	"AMBER",
	"SUCCESS_TEXT",
	"INFO_TEXT",
	"WARN_TEXT",
	"ROW",
	"ROW_ACTIVE",
	"CARD",
	"TRACK",
	"INK",
	"TEXT",
	"MUTED",
}

local MAX_COLOR_DIST = 0.03

local function colorDist(a: Color3, b: Color3): number
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B)
end

local function matchPaletteColor(
	color: Color3,
	keys: { string },
	fromPal: { [string]: Color3 },
	toPal: { [string]: Color3 }
): Color3?
	local bestKey: string? = nil
	local bestDist = MAX_COLOR_DIST
	for _, key in keys do
		local dist = colorDist(color, fromPal[key])
		if dist < bestDist then
			bestDist = dist
			bestKey = key
		end
	end
	return if bestKey then toPal[bestKey] else nil
end

local lastColorblind: boolean = false

local function retintGui(colorblind: boolean)
	local nextState = colorblind == true
	if nextState == lastColorblind then
		return
	end
	lastColorblind = nextState
	local fromPal = if nextState then UiKit.STANDARD_PALETTE else UiKit.COLORBLIND_PALETTE
	local toPal = if nextState then UiKit.COLORBLIND_PALETTE else UiKit.STANDARD_PALETTE
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") and not SKIP_GUIS[gui.Name] then
			for _, obj in gui:GetDescendants() do
				if obj:IsA("GuiObject") then
					local nextBg = matchPaletteColor(obj.BackgroundColor3, BG_KEYS, fromPal, toPal)
					if nextBg then
						obj.BackgroundColor3 = nextBg
					end
					if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
						local textObj = obj :: TextLabel
						local nextFg =
							matchPaletteColor(textObj.TextColor3, FG_KEYS, fromPal, toPal)
						if nextFg then
							textObj.TextColor3 = nextFg
						end
					end
				elseif obj:IsA("UIStroke") then
					local nextStroke = matchPaletteColor(obj.Color, STROKE_KEYS, fromPal, toPal)
					if nextStroke then
						obj.Color = nextStroke
					end
				end
			end
		end
	end
end

UiKit.onPaletteChanged(retintGui)

player:GetAttributeChangedSignal("Client_ColorblindSafe"):Connect(function()
	local enabled = player:GetAttribute("Client_ColorblindSafe") == true
	UiKit.setColorblindSafe(enabled)
	retintGui(enabled)
end)
if player:GetAttribute("Client_ColorblindSafe") == true then
	UiKit.setColorblindSafe(true)
	retintGui(true)
end
