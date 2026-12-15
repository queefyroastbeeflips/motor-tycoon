--!nonstrict
-- UiSkin: one look for every panel and button the game makes (rounded corners, a soft edge, a gentle gradient,
-- capped button text and press feedback). It only adds decoration; positions, sizes and colours stay as built.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local PALETTE = UiKit.PALETTE
local FONTS = UiKit.FONTS
local TYPE_SCALE = UiKit.TYPE_SCALE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local function reducedMotion(): boolean
	if Settings.get(player, "reducedMotion") == true then
		return true
	end
	local ok, value = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and value == true
end

local SKIP_GUIS = { TouchGui = true, Freecam = true, Chat = true, BubbleChat = true }
local QUICK = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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
		s.Color = PALETTE.TEXT
		s.Transparency = transparency
		s.Thickness = thickness
		s.Parent = object
	end
end

local function sheen(object: GuiObject, bottom: number)
	if not has(object, "UIGradient") then
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(bottom, bottom, bottom))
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
	local function to(value: number)
		if active then
			active:Cancel()
			active = nil
		end
		if reducedMotion() then
			scale.Scale = 1
			return
		end
		local tween = TweenService:Create(scale, QUICK, { Scale = value })
		active = tween
		tween:Play()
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
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if active then
			active:Cancel()
			active = nil
		end
		if panel.Visible then
			if reducedMotion() then
				scale.Scale = 1
				return
			end
			scale.Scale = 0.92
			local tween = TweenService:Create(scale, POP, { Scale = 1 })
			active = tween
			tween:Play()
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
				limit.MaxTextSize = UiKit.fontSize(TYPE_SCALE.TITLE)
				limit.Parent = object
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

local function closeColorSq(a: Color3, b: Color3): boolean
	return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.05
end

local function retintGui(colorblind: boolean)
	local fromPal = if colorblind then UiKit.STANDARD_PALETTE else UiKit.COLORBLIND_PALETTE
	local toPal = if colorblind then UiKit.COLORBLIND_PALETTE else UiKit.STANDARD_PALETTE
	local swapKeys = {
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
	for _, gui in playerGui:GetChildren() do
		if gui:IsA("ScreenGui") and not SKIP_GUIS[gui.Name] then
			for _, obj in gui:GetDescendants() do
				if obj:IsA("GuiObject") then
					for _, key in swapKeys do
						if closeColorSq(obj.BackgroundColor3, fromPal[key]) then
							obj.BackgroundColor3 = toPal[key]
							break
						end
					end
					if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
						if closeColorSq((obj :: TextLabel).TextColor3, fromPal.ERROR) then
							(obj :: TextLabel).TextColor3 = toPal.ERROR
						elseif closeColorSq((obj :: TextLabel).TextColor3, fromPal.GOLD) then
							(obj :: TextLabel).TextColor3 = toPal.GOLD
						end
					end
				elseif obj:IsA("UIStroke") and closeColorSq(obj.Color, fromPal.GOLD) then
					obj.Color = toPal.GOLD
				end
			end
		end
	end
end

player:GetAttributeChangedSignal("Client_ColorblindSafe"):Connect(function()
	local enabled = player:GetAttribute("Client_ColorblindSafe") == true
	UiKit.setColorblindSafe(enabled)
	retintGui(enabled)
end)
if player:GetAttribute("Client_ColorblindSafe") == true then
	UiKit.setColorblindSafe(true)
	retintGui(true)
end
