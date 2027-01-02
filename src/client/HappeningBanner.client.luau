--!strict
-- C153: one-line banner for the weekly happening. Display only: reads the attributes HappeningsService publishes
-- on ReplicatedStorage; hidden while the happenings flag is off. No tween, so reduced motion is respected.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Helper = require(script.Parent:WaitForChild("HappeningHelper"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "HappeningBanner"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Name = "HappeningBannerLabel"
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 4)
label.Size = UDim2.new(0.9, 0, 0, 40)
label.SizeConstraint = Enum.SizeConstraint.RelativeXY
label.BackgroundTransparency = 0.3
label.BackgroundColor3 = UiKit.PALETTE.INK
label.TextColor3 = UiKit.PALETTE.TEXT
label.Font = UiKit.FONTS.BODY
label.TextSize = UiKit.fontSize(14)
label.TextWrapped = true
label.TextScaled = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(520, 48)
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
pad.PaddingTop = UDim.new(0, 3)
pad.PaddingBottom = UDim.new(0, 3)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
textLimit.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.TEXT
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
		local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local minimapSize = if view.Y < 500 then 100 elseif isPhone or view.X < 500 then 120 else 170
		local chipW = if view.X < 520 or view.Y < 500
			then 146
			else math.clamp(math.floor(146 * scale + 0.5), 146, 204)
		local rightReserved = 14 + minimapSize + 10 + chipW + 12
		local maxTextPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = maxTextPx
		label.TextSize = maxTextPx
		if view.X < 500 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local bannerW = math.clamp(view.X - leftMargin - minimapSize - 25, 180, 204)
			local bannerH = if scale > 1 then 48 else 44
			pad.PaddingTop = UDim.new(0, 2)
			pad.PaddingBottom = UDim.new(0, 2)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 4)
			label.Size = UDim2.fromOffset(bannerW, bannerH)
			limit.MaxSize = Vector2.new(bannerW, 48)
		elseif view.X < 1220 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local bannerW = math.clamp(view.X - leftMargin - rightReserved, 240, 520)
			local bannerH = if scale > 1 then 48 else 44
			pad.PaddingTop = UDim.new(0, 2)
			pad.PaddingBottom = UDim.new(0, 2)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 4)
			label.Size = UDim2.fromOffset(bannerW, bannerH)
			limit.MaxSize = Vector2.new(bannerW, 48)
		else
			local maxW = math.clamp(math.round(520 * (0.75 + 0.25 * scale)), 520, 580)
			local bannerH = math.clamp(math.round(40 * scale), 40, 52)
			pad.PaddingTop = UDim.new(0, 3)
			pad.PaddingBottom = UDim.new(0, 3)
			if view.X * 0.5 + maxW * 0.5 > view.X - rightReserved then
				local leftMargin = math.max(15, math.ceil(view.X * 0.04))
				local bannerW = math.clamp(view.X - leftMargin - rightReserved, 320, maxW)
				label.AnchorPoint = Vector2.new(0, 0)
				label.Position = UDim2.fromOffset(leftMargin, 4)
				label.Size = UDim2.fromOffset(bannerW, bannerH)
				limit.MaxSize = Vector2.new(bannerW, 52)
			else
				label.AnchorPoint = Vector2.new(0.5, 0)
				label.Position = UDim2.new(0.5, 0, 0, 4)
				label.Size = UDim2.new(0.9, 0, 0, bannerH)
				limit.MaxSize = Vector2.new(maxW, 52)
			end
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

local function refresh()
	local text = Helper.bannerText(
		ReplicatedStorage:GetAttribute("HappeningName"),
		ReplicatedStorage:GetAttribute("HappeningLine"),
		ReplicatedStorage:GetAttribute("HappeningEndsAt"),
		os.time()
	)
	label.Text = text or ""
	label.Visible = text ~= nil
end

refresh()
for _, name in { "HappeningName", "HappeningLine", "HappeningEndsAt" } do
	ReplicatedStorage:GetAttributeChangedSignal(name):Connect(refresh)
end
