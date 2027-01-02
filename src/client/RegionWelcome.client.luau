--!strict
-- G63: a short "Welcome to <region>" banner the first time you drive into a place each session. Display only, no
-- server data and no tween (reduced motion safe). Checks twice a second, nothing per frame.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Regions = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Regions")
) :: any
local Helper = require(script.Parent:WaitForChild("RegionWelcomeHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "RegionWelcome"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Name = "RegionWelcomeLabel"
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 52)
label.Size = UDim2.new(0.8, 0, 0, 40)
label.BackgroundTransparency = 0.25
label.BackgroundColor3 = UiKit.PALETTE.INK
label.TextColor3 = UiKit.PALETTE.GOLD
label.Font = UiKit.FONTS.BOLD
label.TextSize = UiKit.fontSize(18)
label.TextWrapped = true
label.TextScaled = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(420, 56)
limit.Parent = label
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = UiKit.PALETTE.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.PaddingTop = UDim.new(0, 4)
pad.PaddingBottom = UDim.new(0, 4)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
textLimit.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.GOLD
	stroke.Color = pal.GOLD
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

do
	local sizeConn: RBXScriptConnection? = nil
	local function layoutBanner()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local scale = math.clamp(UiKit.textScale(), 1, 1.4)
		local narrow = view.X < 500
		local short = view.Y < 500
		local maxTextPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = maxTextPx
		label.TextSize = maxTextPx
		if narrow then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local bannerW = math.clamp(view.X - leftMargin - 188, 152, 172)
			pad.PaddingTop = UDim.new(0, 3)
			pad.PaddingBottom = UDim.new(0, 3)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 144)
			label.Size = UDim2.fromOffset(bannerW, 54)
			limit.MaxSize = Vector2.new(bannerW, 56)
		elseif short then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local bannerW = math.clamp(view.X - leftMargin - 400, 190, 224)
			pad.PaddingTop = UDim.new(0, 3)
			pad.PaddingBottom = UDim.new(0, 3)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 146)
			label.Size = UDim2.fromOffset(bannerW, 44)
			limit.MaxSize = Vector2.new(bannerW, 48)
		elseif view.X < 1100 then
			local bannerW = math.clamp(math.round((view.X - 380) * (0.7 + 0.3 * scale)), 260, 480)
			local bannerH = math.clamp(math.round(44 * (0.6 + 0.4 * scale)), 44, 54)
			pad.PaddingTop = UDim.new(0, 4)
			pad.PaddingBottom = UDim.new(0, 4)
			label.AnchorPoint = Vector2.new(0.5, 0)
			label.Position = UDim2.new(0.5, 0, 0, 96)
			label.Size = UDim2.fromOffset(bannerW, bannerH)
			limit.MaxSize = Vector2.new(bannerW, 56)
		else
			local maxW = math.clamp(math.round(420 * (0.7 + 0.3 * scale)), 420, 480)
			local bannerH = math.clamp(math.round(40 * scale), 40, 56)
			local topY = if scale > 1 then 60 else 56
			pad.PaddingTop = UDim.new(0, 4)
			pad.PaddingBottom = UDim.new(0, 4)
			label.AnchorPoint = Vector2.new(0.5, 0)
			label.Position = UDim2.new(0.5, 0, 0, topY)
			label.Size = UDim2.new(0.8, 0, 0, bannerH)
			limit.MaxSize = Vector2.new(maxW, 56)
		end
	end
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutBanner)
		end
		layoutBanner()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layoutBanner)
end

local seen: { [string]: boolean } = {}
local shownAt = 0

while true do
	task.wait(0.5)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local region = Regions.at(root.Position.X, root.Position.Z)
		local text = Helper.visit(seen, if region then region.name else nil)
		if text then
			label.Text = text
			label.Visible = true
			shownAt = os.clock()
		end
	end
	if label.Visible and os.clock() - shownAt > 4 then
		label.Visible = false
	end
end
