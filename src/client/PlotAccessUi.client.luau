--!strict
-- Who can visit panel (V2-8), opened by the Yard Office prompt. Display only: every change goes to the server
-- through PlotAccess and the server sends back the list in PlotAccessState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PlotAccessUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 1 -- over the HUD buttons, which cover the panel on phones (QA 78)
gui.Parent = playerGui

local backdrop = Instance.new("Frame")
backdrop.Name = "ModalBackdrop"
backdrop.Size = UDim2.fromScale(1, 1)
backdrop.BackgroundColor3 = UiKit.PALETTE.INK
backdrop.BackgroundTransparency = 0.45
backdrop.BorderSizePixel = 0
backdrop.Active = true
backdrop.Selectable = false
backdrop.Visible = false
backdrop.ZIndex = 4
backdrop.Parent = gui

local frame = Instance.new("Frame")
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
local list: ScrollingFrame
local lastExternalFocus: GuiObject? = nil
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = frame.Visible
	if frame.Visible then
		list.CanvasPosition = Vector2.zero
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(frame) then
			lastExternalFocus = currentSel
		end
	else
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		if restoreTarget then
			task.defer(function()
				if
					not frame.Visible
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(frame)
					)
				then
					GuiService.SelectedObject = restoreTarget
				end
			end)
		end
	end
end)
UiKit.fit(frame, 520, 420)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = UiKit.PALETTE.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame

local function text(parent: Instance, value: string, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextColor3 = UiKit.PALETTE.TEXT
	label.TextScaled = true
	label.Font = F.REGULAR
	label.Text = value
	label.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(18)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = label
	return label
end

local function button(parent: Instance, value: string, size: UDim2, position: UDim2): TextButton
	local pal = UiKit.PALETTE
	local made = Instance.new("TextButton")
	made.Size = size
	made.Position = position
	made.BackgroundColor3 = pal.DISABLED
	made.TextColor3 = pal.TEXT
	made.TextScaled = true
	made.TextWrapped = true
	made.TextTruncate = Enum.TextTruncate.AtEnd
	made.Font = F.BOLD
	made.Text = value
	made.Parent = parent
	Instance.new("UICorner", made).CornerRadius = UDim.new(0, 8)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(16)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = made
	UiKit.wireFeedback(made, "click")
	return made
end

local titleLabel =
	text(frame, Strings.t("PLOT_TITLE"), UDim2.new(1, -70, 0, 30), UDim2.fromOffset(12, 6))
titleLabel.Font = F.BOLD
titleLabel.TextColor3 = UiKit.PALETTE.GOLD
local descLabel =
	text(frame, Strings.t("PLOT_DESC"), UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 40))
descLabel.TextColor3 = UiKit.PALETTE.MUTED
local close = button(frame, Strings.t("CLOSE"), UDim2.fromOffset(44, 44), UDim2.new(1, -52, 0, 4))
close.Name = "Close"
close.BackgroundColor3 = UiKit.PALETTE.RED
close.Activated:Connect(function()
	frame.Visible = false
end)

list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -132)
list.Position = UDim2.fromOffset(10, 76)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Selectable = false
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
ShopCardHelper.connectScrollIntoView(list, false, 8)
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingBottom = UDim.new(0, 12)
listPad.Parent = list

local clear =
	button(frame, Strings.t("PLOT_CLEAR"), UDim2.fromOffset(180, 44), UDim2.new(0, 10, 1, -50))
clear.Activated:Connect(function()
	Remotes.get("PlotAccess"):FireServer("clear")
end)

UiKit.focusOnOpen(frame, function()
	return close
end)

type AccessRow = { userId: number, name: string, role: string }
local lastRows: { AccessRow } = {}

local function render(rows: { AccessRow })
	lastRows = rows
	local pal = UiKit.PALETTE
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if #rows == 0 then
		local emptyLbl = text(
			list,
			Strings.t("PLOT_EMPTY"),
			UDim2.new(1, -8, 0, math.max(30, UiKit.fontSize(18) + 8)),
			UDim2.new()
		)
		emptyLbl.TextColor3 = pal.MUTED
		close.NextSelectionDown = clear
		clear.NextSelectionUp = close
	else
		local nameH =
			math.max(26, UiKit.fontSize(18) * (if UiKit.textScale() > 1.1 then 2 else 1) + 6)
		local rowH = math.max(48, nameH + 22)
		local rowButtons: { GuiObject } = {}
		for _, row in rows do
			local line = Instance.new("Frame")
			line.Size = UDim2.new(1, -8, 0, rowH)
			line.BackgroundColor3 = pal.ROW
			line.Parent = list
			Instance.new("UICorner", line).CornerRadius = UDim.new(0, 8)
			text(
				line,
				row.name,
				UDim2.new(1, -200, 0, nameH),
				UDim2.new(0, 8, 0.5, -math.floor(nameH / 2))
			)
			for i, choice in
				{ { "trusted", Strings.t("PLOT_TRUST") }, { "blocked", Strings.t("PLOT_BLOCK") } }
			do
				local role, word = choice[1], choice[2]
				local on = row.role == role
				local made = button(
					line,
					if on then Strings.t("PLOT_UNDO") else word,
					UDim2.fromOffset(88, 44),
					UDim2.new(1, -190 + (i - 1) * 94, 0.5, -22)
				)
				if on then
					made.BackgroundColor3 = if role == "trusted" then pal.GREEN else pal.RED
					made.Text = if role == "trusted"
						then Strings.t("PLOT_TRUSTED")
						else Strings.t("PLOT_BLOCKED")
				end
				made.Activated:Connect(function()
					Remotes.get("PlotAccess")
						:FireServer("set", row.userId, if on then "visitor" else role)
				end)
				table.insert(rowButtons, made)
			end
		end
		UiKit.wireFocusOrder(rowButtons, 2, false)
		if #rowButtons > 0 then
			close.NextSelectionDown = rowButtons[1]
			for i = 1, math.min(2, #rowButtons) do
				rowButtons[i].NextSelectionUp = close
			end
			for i = math.max(1, #rowButtons - 1), #rowButtons do
				rowButtons[i].NextSelectionDown = clear
			end
			clear.NextSelectionUp = rowButtons[#rowButtons]
		end
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = clear
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	titleLabel.TextColor3 = pal.GOLD
	descLabel.TextColor3 = pal.MUTED
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	clear.BackgroundColor3 = pal.DISABLED
	clear.TextColor3 = pal.TEXT
	if frame.Visible then
		render(lastRows)
	end
end

UiKit.onPaletteChanged(applyPalette)

local function setMax(inst: GuiObject, basePx: number)
	local limit = inst:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = UiKit.fontSize(basePx)
	end
end

local function applyTextScale()
	setMax(titleLabel, 18)
	setMax(descLabel, 18)
	setMax(close, 16)
	setMax(clear, 16)
	local titleH = math.max(30, UiKit.fontSize(18) + 8)
	local descH = math.max(
		34,
		math.floor(UiKit.fontSize(18) * (if UiKit.textScale() > 1.1 then 2.4 else 1.8) + 8)
	)
	local descY = 6 + titleH + 4
	local listTop = math.max(76, descY + descH + 6)
	titleLabel.Size = UDim2.new(1, -70, 0, titleH)
	descLabel.Position = UDim2.fromOffset(12, descY)
	descLabel.Size = UDim2.new(1, -24, 0, descH)
	list.Position = UDim2.fromOffset(10, listTop)
	list.Size = UDim2.new(1, -20, 1, -(listTop + 56))
	if frame.Visible then
		render(lastRows)
	end
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

Remotes.get("PlotAccessState").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { rows: unknown, open: unknown }
	if typeof(data.rows) ~= "table" then
		return
	end
	if data.open == true then
		frame.Visible = true
	end
	if frame.Visible then
		render(data.rows :: { AccessRow })
	end
end)
