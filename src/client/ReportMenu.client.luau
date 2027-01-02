--!strict
-- Report / mute / block menu (C62 / G60). Server side is ModerationService (flag moderation): it sets the player
-- attribute ModerationOn, so this stays hidden while the flag is off. Report and Block use a 2-step confirm flow
-- so neither fires on 1 click; Mute is local and filters TextChatService safely.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Moderation = require(ReplicatedStorage:WaitForChild("Shared").Config.Moderation)
local ModerationUiHelper = require(script.Parent:WaitForChild("ModerationUiHelper"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = Remotes.get("ModerationAction")

local muteState = ModerationUiHelper.newMuteState()
ModerationUiHelper.installTextChatHook(muteState)

local confirmState = ModerationUiHelper.newConfirmState()

local gui = Instance.new("ScreenGui")
gui.Name = "ReportMenu"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 18
gui.Enabled = true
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

local card = Instance.new("Frame")
card.Name = "ReportCard"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(460, 400)
card.BackgroundColor3 = UiKit.PALETTE.INK
card.Visible = false
card.ZIndex = 5
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = card
local cardStroke = Instance.new("UIStroke")
cardStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
cardStroke.Color = UiKit.PALETTE.GOLD
cardStroke.Thickness = 1.5
cardStroke.Transparency = 0.45
cardStroke.Parent = card

UiKit.fit(card, 460, 400)
UiKit.enforce(gui)

local function button(
	parent: Instance,
	text: string,
	w: number,
	color: Color3,
	textColor: Color3?
): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(math.max(ModerationUiHelper.MIN_TOUCH_TARGET, w), 44)
	b.BackgroundColor3 = color
	b.TextColor3 = textColor or UiKit.PALETTE.INK
	b.Font = F.BOLD
	b.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	b.Text = text
	b.TextTruncate = Enum.TextTruncate.AtEnd
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	UiKit.wireFeedback(b, "click")
	return b
end

local title = Instance.new("TextLabel")
title.Name = "Title"
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -24, 0, 32)
title.Font = F.TITLE
title.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.TITLE)
title.TextColor3 = UiKit.PALETTE.GOLD
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = Strings.t("REPORT_TITLE")
title.Parent = card

local statusBanner = Instance.new("Frame")
statusBanner.Name = "StatusBanner"
statusBanner.Position = UDim2.fromOffset(10, 44)
statusBanner.Size = UDim2.new(1, -20, 0, 32)
statusBanner.BackgroundColor3 = UiKit.PALETTE.CARD
statusBanner.BackgroundTransparency = 0.1
statusBanner.Visible = false
statusBanner.Parent = card
local statusCorner = Instance.new("UICorner")
statusCorner.CornerRadius = UDim.new(0, 8)
statusCorner.Parent = statusBanner
local statusStroke = Instance.new("UIStroke")
statusStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
statusStroke.Color = UiKit.PALETTE.GOLD
statusStroke.Thickness = 1
statusStroke.Transparency = 0.35
statusStroke.Parent = statusBanner

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "StatusLabel"
statusLabel.BackgroundTransparency = 1
statusLabel.Position = UDim2.fromOffset(10, 0)
statusLabel.Size = UDim2.new(1, -20, 1, 0)
statusLabel.Font = F.BODY
statusLabel.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
statusLabel.TextColor3 = UiKit.PALETTE.TEXT
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
statusLabel.Text = ""
statusLabel.Parent = statusBanner

local list = Instance.new("ScrollingFrame")
list.Name = "PlayerList"
list.BackgroundColor3 = UiKit.PALETTE.TRACK
list.BackgroundTransparency = 0.3
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(10, 46)
list.Size = UDim2.new(1, -20, 1, -108)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 4
list.Selectable = false
list.Parent = card
ShopCardHelper.connectScrollIntoView(list, false, 6)
local listCorner = Instance.new("UICorner")
listCorner.CornerRadius = UDim.new(0, 8)
listCorner.Parent = list
local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 4)
listPad.PaddingBottom = UDim.new(0, 12)
listPad.PaddingLeft = UDim.new(0, 4)
listPad.PaddingRight = UDim.new(0, 4)
listPad.Parent = list
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local close =
	button(card, Strings.t("REPORT_CLOSE"), 140, UiKit.PALETTE.GOLD, UiKit.PALETTE.ON_GOLD)
close.Name = "CloseButton"
close.AnchorPoint = Vector2.new(0.5, 1)
close.Position = UDim2.new(0.5, 0, 1, -10)

local REASON_KEYS: { [string]: string } = {
	scam = Strings.t("REPORT_scam"),
	harassment = Strings.t("REPORT_harassment"),
	griefing = Strings.t("REPORT_griefing"),
	cheating = Strings.t("REPORT_cheating"),
	other = Strings.t("REPORT_other"),
}

local statusAccentKey = "GOLD"
local firstFocusControl: GuiObject? = nil
local render: () -> ()

local function syncListBounds()
	local headerH = math.max(32, UiKit.fontSize(UiKit.TYPE_SCALE.TITLE) + 8)
	title.Size = UDim2.new(1, -24, 0, headerH)
	local bannerH = math.max(32, UiKit.fontSize(UiKit.TYPE_SCALE.BODY) + 14)
	statusBanner.Position = UDim2.fromOffset(10, 12 + headerH)
	statusBanner.Size = UDim2.new(1, -20, 0, bannerH)
	local topOffset = 14 + headerH + (if statusBanner.Visible then bannerH + 6 else 0)
	list.Position = UDim2.fromOffset(10, topOffset)
	list.Size = UDim2.new(1, -20, 1, -(topOffset + 62))
end

local function clearStatus()
	statusLabel.Text = ""
	statusBanner.Visible = false
	syncListBounds()
end

local function showStatus(text: string, accentKey: string?)
	if text == "" then
		clearStatus()
		return
	end
	statusAccentKey = accentKey or "GOLD"
	statusLabel.Text = text
	statusStroke.Color = UiKit.PALETTE[statusAccentKey] or UiKit.PALETTE.GOLD
	statusBanner.Visible = true
	syncListBounds()
	statusBanner.BackgroundTransparency = 1
	statusLabel.TextTransparency = 1
	Motion.tween(
		statusBanner,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ BackgroundTransparency = 0.1 },
		{ player = player }
	)
	Motion.tween(
		statusLabel,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ TextTransparency = 0 },
		{ player = player }
	)
end

local function currentRowWidth(): number
	if list.AbsoluteSize.X > 40 then
		return list.AbsoluteSize.X - 14
	end
	local camera = Workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local rect =
		UiKit.fitRect(vp.X, vp.Y, ModerationUiHelper.PANEL_MAX_W, ModerationUiHelper.PANEL_MAX_H)
	return rect.width - 34
end

function render()
	local pal = UiKit.PALETTE
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end

	local focusItems: { GuiObject } = {}

	local confirmBtnH = math.max(44, UiKit.fontSize(UiKit.TYPE_SCALE.BODY) + 22)
	if confirmState.pendingMode == "report" and confirmState.targetUserId then
		local targetName = confirmState.targetName or ""
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size =
			UDim2.new(1, -8, 0, math.max(42, UiKit.fontSize(UiKit.TYPE_SCALE.HEADING) * 2 + 8))
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.TextWrapped = true
		label.Font = F.BOLD
		label.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
		label.TextColor3 = pal.TEXT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = Strings.fmt("REPORT_CONFIRM", targetName)
		label.Parent = list

		for _, reason in Moderation.REASONS do
			local b = button(list, REASON_KEYS[reason] or reason, 300, pal.GOLD, pal.ON_GOLD)
			b.Size = UDim2.new(1, -4, 0, confirmBtnH)
			b.Activated:Connect(function()
				local ok, uid, validReason = ModerationUiHelper.confirmReport(confirmState, reason)
				if ok and uid and validReason then
					remote:FireServer("report", uid, validReason)
					showStatus(ModerationUiHelper.statusMessage("reported", targetName), "GOLD")
				end
				render()
			end)
			table.insert(focusItems, b)
		end

		local no = button(list, Strings.t("REPORT_NO"), 300, pal.ROW, pal.TEXT)
		no.Size = UDim2.new(1, -4, 0, confirmBtnH)
		no.Activated:Connect(function()
			ModerationUiHelper.cancelConfirm(confirmState)
			render()
		end)
		table.insert(focusItems, no)
		table.insert(focusItems, close)
		UiKit.wireFocusOrder(focusItems, 1, false)
		firstFocusControl = focusItems[1] or close
		return
	end

	if confirmState.pendingMode == "block" and confirmState.targetUserId then
		local targetName = confirmState.targetName or ""
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size =
			UDim2.new(1, -8, 0, math.max(56, UiKit.fontSize(UiKit.TYPE_SCALE.HEADING) * 2 + 12))
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.TextWrapped = true
		label.Font = F.BOLD
		label.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
		label.TextColor3 = pal.TEXT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = Strings.fmt("REPORT_BLOCK_CONFIRM", targetName)
		label.Parent = list

		local yes = button(list, Strings.t("REPORT_BLOCK_YES"), 300, pal.RED, pal.TEXT)
		yes.Size = UDim2.new(1, -4, 0, confirmBtnH)
		yes.Activated:Connect(function()
			local ok, uid = ModerationUiHelper.confirmBlock(confirmState)
			if ok and uid then
				remote:FireServer("block", uid)
				showStatus(ModerationUiHelper.statusMessage("blocked", targetName), "ERROR")
			end
			render()
		end)
		table.insert(focusItems, yes)

		local no = button(list, Strings.t("REPORT_NO"), 300, pal.ROW, pal.TEXT)
		no.Size = UDim2.new(1, -4, 0, confirmBtnH)
		no.Activated:Connect(function()
			ModerationUiHelper.cancelConfirm(confirmState)
			render()
		end)
		table.insert(focusItems, no)
		table.insert(focusItems, close)
		UiKit.wireFocusOrder(focusItems, 1, false)
		firstFocusControl = focusItems[1] or close
		return
	end

	local blocked = ModerationUiHelper.parseBlockedIds(player:GetAttribute("BlockedIds"))
	local rl = ModerationUiHelper.rowLayout(currentRowWidth(), UiKit.textScale())
	local shown = 0
	local rowControls: { { rep: TextButton, mute: TextButton, blk: TextButton } } = {}

	for _, other in Players:GetPlayers() do
		if other ~= player then
			shown += 1
			local row = Instance.new("Frame")
			row.BackgroundColor3 = pal.CARD
			row.Size = UDim2.new(1, -4, 0, rl.rowHeight)
			row.Parent = list
			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 8)
			rowCorner.Parent = row

			local nameLabel = Instance.new("TextLabel")
			nameLabel.BackgroundTransparency = 1
			nameLabel.Position = UDim2.fromOffset(rl.nameX, rl.nameY)
			nameLabel.Size = UDim2.fromOffset(rl.nameWidth, rl.nameHeight)
			nameLabel.TextXAlignment = Enum.TextXAlignment.Left
			nameLabel.Font = F.BOLD
			nameLabel.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
			nameLabel.TextColor3 = pal.TEXT
			nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
			nameLabel.Text = other.DisplayName
			nameLabel.Parent = row

			local rep = button(row, Strings.t("REPORT_REPORT"), rl.report.w, pal.GOLD, pal.ON_GOLD)
			rep.Position = UDim2.fromOffset(rl.report.x, rl.report.y)
			rep.Size = UDim2.fromOffset(rl.report.w, rl.report.h)
			rep.Activated:Connect(function()
				ModerationUiHelper.beginReport(confirmState, other.UserId, other.DisplayName)
				render()
			end)

			local muted = ModerationUiHelper.isMuted(muteState, other.UserId)
			local muteBtn = button(
				row,
				Strings.t(if muted then "REPORT_UNMUTE" else "REPORT_MUTE"),
				rl.mute.w,
				if muted then pal.ROW_ACTIVE else pal.BLUE,
				pal.TEXT
			)
			muteBtn.Position = UDim2.fromOffset(rl.mute.x, rl.mute.y)
			muteBtn.Size = UDim2.fromOffset(rl.mute.w, rl.mute.h)
			muteBtn.Activated:Connect(function()
				local nowMuted = ModerationUiHelper.toggleMute(muteState, other.UserId)
				ModerationUiHelper.syncTextChatSources(muteState)
				showStatus(
					ModerationUiHelper.statusMessage(
						if nowMuted then "muted" else "unmuted",
						other.DisplayName
					),
					"INFO_TEXT"
				)
				render()
			end)

			local isBlocked = blocked[other.UserId] == true
			local blk = button(
				row,
				Strings.t(if isBlocked then "REPORT_UNBLOCK" else "REPORT_BLOCK"),
				rl.block.w,
				if isBlocked then pal.ROW else pal.RED,
				pal.TEXT
			)
			blk.Position = UDim2.fromOffset(rl.block.x, rl.block.y)
			blk.Size = UDim2.fromOffset(rl.block.w, rl.block.h)
			blk.Activated:Connect(function()
				if isBlocked then
					remote:FireServer("unblock", other.UserId)
					showStatus(
						ModerationUiHelper.statusMessage("unblocked", other.DisplayName),
						"GOLD"
					)
				else
					ModerationUiHelper.beginBlock(confirmState, other.UserId, other.DisplayName)
					render()
				end
			end)

			table.insert(rowControls, { rep = rep, mute = muteBtn, blk = blk })
			table.insert(focusItems, rep)
			table.insert(focusItems, muteBtn)
			table.insert(focusItems, blk)
		end
	end

	if shown == 0 then
		local none = Instance.new("TextLabel")
		none.BackgroundTransparency = 1
		none.Size = UDim2.new(1, -8, 0, 44)
		none.Font = F.BODY
		none.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
		none.TextColor3 = pal.MUTED
		none.Text = Strings.t("REPORT_NONE")
		none.Parent = list
	end

	table.insert(focusItems, close)
	UiKit.wireFocusOrder(focusItems, 1, false)
	for i, entry in rowControls do
		entry.rep.NextSelectionRight = entry.mute :: any
		entry.mute.NextSelectionLeft = entry.rep :: any
		entry.mute.NextSelectionRight = entry.blk :: any
		entry.blk.NextSelectionLeft = entry.mute :: any
		local prevRow = if i > 1 then rowControls[i - 1] else nil
		local nextRow = if i < #rowControls then rowControls[i + 1] else nil
		entry.rep.NextSelectionUp = (if prevRow then prevRow.rep else nil) :: any
		entry.mute.NextSelectionUp = (if prevRow then prevRow.mute else nil) :: any
		entry.blk.NextSelectionUp = (if prevRow then prevRow.blk else nil) :: any
		entry.rep.NextSelectionDown = (if nextRow then nextRow.rep else close) :: any
		entry.mute.NextSelectionDown = (if nextRow then nextRow.mute else close) :: any
		entry.blk.NextSelectionDown = (if nextRow then nextRow.blk else close) :: any
	end
	if #rowControls > 0 then
		close.NextSelectionUp = rowControls[#rowControls].rep :: any
	end
	firstFocusControl = focusItems[1] or close
end

UiKit.focusOnOpen(card, function()
	return firstFocusControl or close
end)
UiKit.closeOnB(card)

card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if card.Visible then
		render()
	end
end)

close.Activated:Connect(function()
	card.Visible = false
end)

-- Small opener, only while the server says moderation is on.
local openGui = Instance.new("ScreenGui")
openGui.Name = "ReportOpen"
openGui.ResetOnSpawn = false
openGui.DisplayOrder = 5
openGui.Enabled = false
openGui.Parent = playerGui
UiKit.enforce(openGui)

local open = button(openGui, Strings.t("REPORT_OPEN"), 84, UiKit.PALETTE.INK, UiKit.PALETTE.TEXT)
open.Name = "OpenButton"
open.Size = UDim2.fromOffset(84, 44)
local openStroke = Instance.new("UIStroke")
openStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
openStroke.Color = UiKit.PALETTE.GOLD
openStroke.Thickness = 1.5
openStroke.Transparency = 0.45
openStroke.Parent = open

local lastExternalFocus: GuiObject? = nil

card:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = card.Visible
	if card.Visible then
		list.CanvasPosition = Vector2.zero
		local currentSel = GuiService.SelectedObject
		if currentSel and not currentSel:IsDescendantOf(card) then
			lastExternalFocus = currentSel
		end
	else
		ModerationUiHelper.cancelConfirm(confirmState)
		clearStatus()
		local restoreTarget = lastExternalFocus
		lastExternalFocus = nil
		task.defer(function()
			if
				not card.Visible
				and (
					GuiService.SelectedObject == nil
					or GuiService.SelectedObject:IsDescendantOf(card)
				)
			then
				if
					restoreTarget
					and restoreTarget.Parent
					and restoreTarget:IsDescendantOf(playerGui)
				then
					GuiService.SelectedObject = restoreTarget
				elseif openGui.Enabled and open.Visible then
					GuiService.SelectedObject = open
				end
			end
		end)
	end
end)

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	card.BackgroundColor3 = pal.INK
	cardStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	statusBanner.BackgroundColor3 = pal.CARD
	statusStroke.Color = pal[statusAccentKey] or pal.GOLD
	statusLabel.TextColor3 = pal.TEXT
	list.BackgroundColor3 = pal.TRACK
	close.BackgroundColor3 = pal.GOLD
	close.TextColor3 = pal.ON_GOLD
	open.BackgroundColor3 = pal.INK
	open.TextColor3 = pal.TEXT
	openStroke.Color = pal.GOLD
	if card.Visible then
		render()
	end
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function applyTextScale()
	title.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.TITLE)
	statusLabel.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	close.TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY)
	open.TextSize = math.clamp(UiKit.fontSize(UiKit.TYPE_SCALE.BODY), UiKit.MIN_BODY_TEXT, 20)
	syncListBounds()
	if card.Visible then
		render()
	end
end

applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function layoutOpener()
	local camera = Workspace.CurrentCamera
	local vp = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local pos = ModerationUiHelper.openerLayout(vp.X, vp.Y, UserInputService.TouchEnabled)
	open.AnchorPoint = Vector2.new(pos.anchorX, pos.anchorY)
	open.Position = UDim2.new(pos.scaleX, pos.offsetX, pos.scaleY, pos.offsetY)
	open.Size = UDim2.fromOffset(pos.width, pos.height)
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutOpener)
		end
		layoutOpener()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

open.Activated:Connect(function()
	if card.Visible then
		card.Visible = false
		return
	end
	ModerationUiHelper.cancelConfirm(confirmState)
	clearStatus()
	render()
	card.Visible = true
end)

local function refreshOpener()
	local on = player:GetAttribute("ModerationOn") == true
	openGui.Enabled = on
	if not on then
		card.Visible = false
	end
end

player:GetAttributeChangedSignal("ModerationOn"):Connect(refreshOpener)
player:GetAttributeChangedSignal("BlockedIds"):Connect(function()
	if card.Visible then
		render()
	end
end)
Players.PlayerAdded:Connect(function()
	if card.Visible then
		render()
	end
end)
Players.PlayerRemoving:Connect(function()
	task.defer(function()
		if card.Visible then
			render()
		end
	end)
end)
refreshOpener()
