--!strict
-- ExploreHud (map lane M5, PLANNER item Z): one small line under the money panel, "Explored 3/9". The server keeps
-- the player attribute LandmarksFound up to date (World/LandmarkService). Nothing here is trusted for rewards.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local LandmarkConfig = require(config:WaitForChild("Landmarks") :: ModuleScript) :: any
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ExploreHud"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.Name = "ExploredLabel"
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -14, 0, 190)
label.Size = UDim2.fromOffset(150, 28)
label.BackgroundColor3 = UiKit.PALETTE.INK
label.BackgroundTransparency = 0.3
label.TextColor3 = UiKit.PALETTE.TEXT
label.Font = UiKit.FONTS.BOLD
label.TextSize = UiKit.fontSize(16)
label.TextWrapped = true
label.TextScaled = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Parent = gui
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
pad.PaddingLeft = UDim.new(0, 6)
pad.PaddingRight = UDim.new(0, 6)
pad.PaddingTop = UDim.new(0, 2)
pad.PaddingBottom = UDim.new(0, 2)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(16))
textLimit.Parent = label

local total = LandmarkConfig.count()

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
	local function layoutChip()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local scale = math.clamp(UiKit.textScale(), 1, 1.4)
		local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local minimapSize = if view.Y < 500 then 100 elseif isPhone or view.X < 500 then 120 else 170
		local chipW = if view.X < 500
			then math.clamp(view.X - 236, 120, 148)
			elseif view.Y < 500 then math.clamp(
				math.floor(140 * (0.65 + 0.35 * scale) + 0.5),
				140,
				162
			)
			else math.clamp(math.floor(150 * (0.5 + 0.5 * scale) + 0.5), 150, 188)
		local chipH = math.clamp(math.floor(28 * (0.5 + 0.5 * scale) + 0.5), 28, 34)
		local padY = if scale > 1 then 1 else 2
		local maxPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(16))
		pad.PaddingTop = UDim.new(0, padY)
		pad.PaddingBottom = UDim.new(0, padY)
		label.Position = UDim2.new(1, -14, 0, 14 + minimapSize + 6)
		label.Size = UDim2.fromOffset(chipW, chipH)
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = maxPx
		label.TextSize = maxPx
	end
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutChip)
		end
		layoutChip()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layoutChip)
end

local function refresh()
	local found = player:GetAttribute("LandmarksFound")
	label.Text =
		Strings.fmt("EXPLORED_HUD_FMT", if typeof(found) == "number" then found else 0, total)
end

refresh()
player:GetAttributeChangedSignal("LandmarksFound"):Connect(refresh)
