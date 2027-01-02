--!strict
-- C159: one-line next free paint goal (same pattern as CosmeticNext) under the HUD. Display only: reads the CosmeticNext attribute the server sets while
-- the cosmeticTrack flag is on; hidden when empty. No tween, so reduced motion is respected.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "CosmeticNext"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.Name = "CosmeticNextLabel"
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 62)
label.Size = UDim2.fromOffset(340, 28)
label.BackgroundTransparency = 0.25
label.BackgroundColor3 = UiKit.PALETTE.INK
label.TextColor3 = UiKit.PALETTE.INFO_TEXT
label.Font = UiKit.FONTS.BODY
label.TextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.TYPE_SCALE.BODY))
label.TextScaled = true
label.TextWrapped = true
label.TextTruncate = Enum.TextTruncate.AtEnd
label.Active = false
label.Selectable = false
label.Visible = false
label.Parent = gui
Instance.new("UICorner", label).CornerRadius = UDim.new(0, 6)
local stroke = Instance.new("UIStroke")
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = UiKit.PALETTE.BLUE
stroke.Thickness = 1
stroke.Transparency = 0.55
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.PaddingTop = UDim.new(0, 3)
pad.PaddingBottom = UDim.new(0, 3)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.TYPE_SCALE.BODY))
textLimit.Parent = label

do
	local sizeConn: RBXScriptConnection? = nil
	local function layoutChip()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local scale = math.clamp(UiKit.textScale(), 1, 1.4)
		local bodySize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.TYPE_SCALE.BODY))
		local rightChipW = math.clamp(math.floor(146 * scale + 0.5), 146, 204)
		local rightReserved = 14 + 170 + 10 + rightChipW + 12
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = bodySize
		label.TextSize = bodySize
		if view.X < 500 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local chipW = math.clamp(view.X - leftMargin - 187, 148, 158)
			local chipH = math.clamp(UiKit.fontSize(44), 48, 62)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 258)
			label.Size = UDim2.fromOffset(chipW, chipH)
		elseif view.Y < 500 then
			local leftX = 162
			local chipW = math.clamp(view.X - leftX - 278, 180, 220)
			local chipH = math.clamp(UiKit.fontSize(36), 44, 52)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftX, 50)
			label.Size = UDim2.fromOffset(chipW, chipH)
		elseif view.X < 1220 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local chipW = math.clamp(view.X - leftMargin - rightReserved, 240, 440)
			local chipH = math.max(30, UiKit.fontSize(26))
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, if scale > 1 then 70 else 54)
			label.Size = UDim2.fromOffset(chipW, chipH)
		else
			local chipW = math.clamp(math.floor(340 * scale + 0.5), 340, 480)
			local chipH = math.max(28, UiKit.fontSize(26))
			local topY = if scale > 1 then 70 else 64
			if view.X * 0.5 + chipW * 0.5 > view.X - rightReserved then
				local leftMargin = math.max(15, math.ceil(view.X * 0.04))
				local fittedW = math.clamp(view.X - leftMargin - rightReserved, 260, chipW)
				label.AnchorPoint = Vector2.new(0, 0)
				label.Position = UDim2.fromOffset(leftMargin, topY)
				label.Size = UDim2.fromOffset(fittedW, chipH)
			else
				label.AnchorPoint = Vector2.new(0.5, 0)
				label.Position = UDim2.new(0.5, 0, 0, topY)
				label.Size = UDim2.fromOffset(chipW, chipH)
			end
		end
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

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.INFO_TEXT
	stroke.Color = pal.BLUE
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

local function refresh()
	local v = player:GetAttribute("CosmeticNext")
	label.Visible = type(v) == "string" and v ~= ""
	label.Text = if type(v) == "string" then v else ""
end

refresh()
player:GetAttributeChangedSignal("CosmeticNext"):Connect(refresh)
