--!nonstrict
-- UiSkin: Clean fallback polish for legacy panels that have not been migrated to UiTheme yet.
-- Skips any object (or descendant of a container) marked with NoAutoSkin = true so themed panels
-- never get double borders, cluttered label outlines, or competing gradients.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local SKIP_GUIS = { TouchGui = true, Freecam = true, Chat = true, BubbleChat = true }
local QUICK = TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local POP = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function has(object: Instance, class: string): boolean
	return object:FindFirstChildOfClass(class) ~= nil
end

local function isOptedOut(object: Instance): boolean
	local node: Instance? = object
	while node and not node:IsA("ScreenGui") do
		if node:GetAttribute("NoAutoSkin") == true then
			return true
		end
		node = node.Parent
	end
	return false
end

local function corner(object: GuiObject, radius: number)
	if not has(object, "UICorner") then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = object
	end
end

local function edge(object: GuiObject, color: Color3, transparency: number, thickness: number)
	if not has(object, "UIStroke") then
		local s = Instance.new("UIStroke")
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		s.Color = color
		s.Transparency = transparency
		s.Thickness = thickness
		s.Parent = object
	end
end

local function press(button: GuiButton)
	if has(button, "UIScale") or button:GetAttribute("HasThemeFeedback") then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Parent = button
	local function to(value: number)
		if UiKit.reducedMotion() then
			scale.Scale = 1
		else
			TweenService:Create(scale, QUICK, { Scale = value }):Play()
		end
	end
	button.MouseEnter:Connect(function()
		to(1.03)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.95)
	end)
	button.MouseButton1Up:Connect(function()
		to(1)
	end)
end

local function pop(panel: GuiObject)
	if has(panel, "UIScale") then
		return
	end
	local scale = Instance.new("UIScale")
	scale.Name = "PanelPop"
	scale.Parent = panel
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible and not UiKit.reducedMotion() then
			scale.Scale = 0.94
			TweenService:Create(scale, POP, { Scale = 1 }):Play()
		end
	end)
end

local function skin(object: Instance)
	if not object:IsA("GuiObject") or object.BackgroundTransparency > 0.85 or isOptedOut(object) then
		return
	end
	local size = object.Size
	local thin = (size.Y.Scale == 0 and size.Y.Offset < 20)
		or (size.X.Scale == 0 and size.X.Offset < 20)
	local shade = size.X.Scale >= 1 and size.Y.Scale >= 1
	if thin or shade then
		return
	end

	if object:IsA("TextButton") or object:IsA("ImageButton") then
		corner(object, UiTheme.RADIUS.Button)
		edge(object, UiTheme.COLOR.BorderSubtle, 0.62, 1.2)
		press(object)
		if object:IsA("TextButton") then
			if object.Font == Enum.Font.Gotham or object.Font == Enum.Font.SourceSans then
				object.Font = UiTheme.FONT.Heading
			end
			if object.TextScaled and not has(object, "UITextSizeConstraint") then
				local limit = Instance.new("UITextSizeConstraint")
				limit.MaxTextSize = 18
				limit.Parent = object
			end
		end
	elseif object:IsA("TextBox") then
		corner(object, UiTheme.RADIUS.Button)
		edge(object, UiTheme.COLOR.BorderSubtle, 0.58, 1.2)
	elseif object:IsA("Frame") or object:IsA("ScrollingFrame") then
		local isMajorPanel = size.Y.Scale > 0.3 or size.Y.Offset >= 140
		corner(object, if isMajorPanel then UiTheme.RADIUS.Panel else UiTheme.RADIUS.Card)
		if isMajorPanel then
			edge(object, UiTheme.COLOR.BorderSubtle, 0.55, 1.25)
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
