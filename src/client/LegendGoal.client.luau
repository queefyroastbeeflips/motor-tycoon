--!strict
-- C158: one-line Legend quest goal under the HUD. Display only: reads the LegendGoal attribute the server sets while
-- the legendQuest flag is on and tier 3 is reached; hidden when empty. No tween, so reduced motion is respected.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "LegendGoal"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 0)
label.Position = UDim2.new(0.5, 0, 0, 36)
label.Size = UDim2.fromOffset(320, 28)
label.BackgroundTransparency = 0.2
label.BackgroundColor3 = UiKit.PALETTE.INK
label.TextColor3 = UiKit.PALETTE.GOLD
label.Font = UiKit.FONTS.BODY
label.TextSize = UiKit.MIN_BODY_TEXT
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
stroke.Color = UiKit.PALETTE.GOLD
stroke.Thickness = 1
stroke.Transparency = 0.45
stroke.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 8)
pad.PaddingRight = UDim.new(0, 8)
pad.PaddingTop = UDim.new(0, 2)
pad.PaddingBottom = UDim.new(0, 2)
pad.Parent = label
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.TYPE_SCALE.BODY))
textLimit.Parent = label
UiKit.enforce(gui)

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
	local function layoutLegend()
		local camera = Workspace.CurrentCamera
		local view = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
		local scale = math.clamp(UiKit.textScale(), 1, 1.4)
		local bodySize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.TYPE_SCALE.BODY))
		textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		textLimit.MaxTextSize = bodySize
		label.TextSize = bodySize
		if view.X < 500 then
			local leftMargin = math.max(15, math.ceil(view.X * 0.04))
			local chipW = math.clamp(view.X - leftMargin - 187, 148, 170)
			local chipH = math.clamp(UiKit.fontSize(42), 44, 60)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftMargin, 326)
			label.Size = UDim2.fromOffset(chipW, chipH)
		elseif view.Y < 500 then
			local leftX = 162
			local chipW = math.clamp(view.X - leftX - 278, 180, 220)
			local chipH = math.clamp(math.floor(30 * (0.6 + 0.4 * scale) + 0.5), 30, 40)
			label.AnchorPoint = Vector2.new(0, 0)
			label.Position = UDim2.fromOffset(leftX, 6)
			label.Size = UDim2.fromOffset(chipW, chipH)
		else
			local chipW = math.clamp(math.floor(320 * scale + 0.5), 320, 448)
			local chipH = math.max(28, UiKit.fontSize(UiKit.TYPE_SCALE.BODY) + 8)
			local rightChipW = if view.X >= 520
				then math.clamp(math.floor(146 * scale + 0.5), 146, 204)
				else 0
			local rightReserved = 14 + 170 + 10 + rightChipW + 12
			if view.X * 0.5 + chipW * 0.5 > view.X - rightReserved then
				local leftMargin = math.max(15, math.ceil(view.X * 0.04))
				local fittedW = math.clamp(view.X - leftMargin - rightReserved, 180, chipW)
				label.AnchorPoint = Vector2.new(0, 0)
				label.Position = UDim2.fromOffset(leftMargin, 36)
				label.Size = UDim2.fromOffset(fittedW, chipH)
			else
				label.AnchorPoint = Vector2.new(0.5, 0)
				label.Position = UDim2.new(0.5, 0, 0, 36)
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
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutLegend)
		end
		layoutLegend()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layoutLegend)
end

local function refresh()
	local v = player:GetAttribute("LegendGoal")
	label.Visible = type(v) == "string" and v ~= ""
	label.Text = if type(v) == "string" then v else ""
end

refresh()
player:GetAttributeChangedSignal("LegendGoal"):Connect(refresh)
