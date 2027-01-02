--!strict
-- C179 + G68: glowing night wreck badge, docked clear of MinimapRing on all viewports.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Helper = require(script.Parent:WaitForChild("WeeklyBoardHelper"))

local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local gui = Instance.new("ScreenGui")
gui.Name = "NightWreckMarker"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -194, 0, 46)
label.Size = UDim2.fromOffset(146, 28)
label.BackgroundColor3 = UiKit.PALETTE.CARD
label.BackgroundTransparency = 0.15
label.TextColor3 = UiKit.PALETTE.INFO_TEXT
label.Font = UiKit.FONTS.BOLD
label.TextSize = UiKit.MIN_BODY_TEXT
label.TextWrapped = true
label.TextScaled = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = UiKit.PALETTE.INFO_TEXT
stroke.Thickness = 1.5
stroke.Transparency = 0.25
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 6)
pad.PaddingRight = UDim.new(0, 6)
pad.PaddingTop = UDim.new(0, 2)
pad.PaddingBottom = UDim.new(0, 2)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
textLimit.Parent = label

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.CARD
	label.TextColor3 = pal.INFO_TEXT
	stroke.Color = pal.INFO_TEXT
end

applyPalette()
UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function updateLayout()
	local cam = Workspace.CurrentCamera
	local vx = if cam then cam.ViewportSize.X else 1280
	local vy = if cam then cam.ViewportSize.Y else 720
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local chipW = if vx < 520 or vy < 500
		then 146
		else math.clamp(math.floor(146 * scale + 0.5), 146, 204)
	local chipH = math.clamp(math.floor(28 * (0.75 + 0.25 * scale) + 0.5), 28, 30)
	local maxPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(15))
	local padY = if scale > 1 then 1 else 2
	pad.PaddingTop = UDim.new(0, padY)
	pad.PaddingBottom = UDim.new(0, padY)
	textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	textLimit.MaxTextSize = maxPx
	label.TextSize = maxPx
	label.Size = UDim2.fromOffset(chipW, chipH)
	local xOff, yOff = Helper.rightChipOffset(vx, vy, isPhone, 2)
	label.Position = UDim2.new(1, xOff, 0, yOff)
end

local function refresh()
	local show = Workspace:GetAttribute("Night")
	if typeof(show) == "boolean" and show == true then
		label.Text = Strings.t("NIGHT_WRECK_GLOWING")
		updateLayout()
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
Workspace:GetAttributeChangedSignal("Night"):Connect(refresh)

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateLayout)
		end
		updateLayout()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(updateLayout)
end
