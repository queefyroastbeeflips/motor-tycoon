--!strict
-- Truck parts panel (opened by the Starter Garage "Truck parts" prompt, key G). Display only: Buy and Fit go to the
-- server through PartsAction and the server decides everything. State arrives in PartsState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = Shared:WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))
local Progression = require(Config:WaitForChild("Progression"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PartsUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 5 -- over the HUD: on phones the Yard / Codex / Paint row covered the title
gui.Parent = playerGui

local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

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
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(520, 420)
frame.BackgroundColor3 = UiKit.PALETTE.INK
frame.Visible = false
frame.ZIndex = 5
frame.Parent = gui
local lastExternalFocus: GuiObject? = nil
frame:GetPropertyChangedSignal("Visible"):Connect(function()
	backdrop.Visible = frame.Visible
	if frame.Visible then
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
local firstFocusControl: GuiObject? = nil
UiKit.fit(frame, 520, 420)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return firstFocusControl or frame:FindFirstChild("Close") :: GuiObject?
end)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = UiKit.PALETTE.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 40)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextTruncate = Enum.TextTruncate.AtEnd
title.TextColor3 = UiKit.PALETTE.GOLD
title.TextScaled = true
title.Font = F.BOLD
title.Text = Strings.t("PARTS_TITLE")
title.Parent = frame
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MaxTextSize = UiKit.fontSize(22)
titleLimit.MinTextSize = UiKit.MIN_BODY_TEXT
titleLimit.Parent = title

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -50, 0, 4)
close.BackgroundColor3 = UiKit.PALETTE.RED
close.TextColor3 = UiKit.PALETTE.TEXT
close.Font = F.BOLD
close.TextScaled = true
close.Text = Strings.t("CLOSE")
close.Parent = frame
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 8)
closeCorner.Parent = close
UiKit.wireFeedback(close, "click")

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -60)
list.Position = UDim2.fromOffset(10, 52)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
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

type RecipeRow = { id: string, name: string, text: string, done: boolean }
type State = {
	owned: { [string]: boolean },
	fitted: { [string]: string },
	recipes: { RecipeRow },
}
local state: State = { owned = {}, fitted = {}, recipes = {} }

local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	bold: boolean?,
	maxTextSize: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = if bold then F.BOLD else F.REGULAR
	l.Text = text
	l.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(maxTextSize or 16)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = l
	return l
end

local function render()
	local pal = UiKit.PALETTE
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local tierValue = player:GetAttribute("Tier")
	local tier = if typeof(tierValue) == "number" then tierValue else 0
	local cam = Workspace.CurrentCamera
	local viewportX = if cam then cam.ViewportSize.X else 1920
	local compact = IconSheet.isCompactCard(viewportX)
	local iconSize = if compact then 40 else 44
	local textX = if compact then 54 else 60
	local order = 0
	local focusItems: { GuiObject } = { close }
	local firstActionControl: GuiObject? = nil
	local titleH = math.max(20, UiKit.fontSize(16) + 4)
	local subH = math.max(18, UiKit.fontSize(14) + 4)
	-- Upgrades built from wreck parts (flag recipes; the server sends no rows while it is off). Shown first.
	local keyValue = player:GetAttribute("BarnKeys")
	if typeof(keyValue) == "number" then
		local badge = Instance.new("Frame")
		badge.LayoutOrder = 0
		badge.Size = UDim2.new(1, -8, 0, math.max(if compact then 54 else 44, titleH + subH + 10))
		badge.BackgroundColor3 = if keyValue > 0 then pal.ROW_ACTIVE else pal.CARD
		badge.Parent = list
		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(0, 6)
		badgeCorner.Parent = badge
		label(
			badge,
			Strings.fmt("PARTS_KEYS", keyValue),
			UDim2.new(1, -16, 0.5, 0),
			UDim2.fromOffset(8, 2),
			if keyValue > 0 then pal.GOLD else pal.TEXT,
			true,
			15
		)
		label(
			badge,
			Strings.t("PARTS_KEYS_HINT"),
			UDim2.new(1, -16, 0.5, -4),
			UDim2.new(0, 8, 0.5, 2),
			pal.TEXT,
			false,
			14
		)
	end
	for i, recipe in state.recipes do
		local rowHeight =
			math.max(if compact then 104 else 68, 14 + titleH + subH + (if compact then 50 else 8))
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, rowHeight)
		row.BackgroundColor3 = if recipe.done then pal.ROW_ACTIVE else pal.ROW
		row.Parent = list
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 6)
		rowCorner.Parent = row
		local iconPos = if compact then UDim2.fromOffset(8, 8) else UDim2.new(0, 8, 0.5, -22)
		local recipeIconKey = IconSheet.keyForInventory("part", recipe.id)
		IconSheet.createIconBadge(
			row,
			recipeIconKey,
			iconSize,
			iconPos,
			if recipe.done then pal.GREEN else pal.GOLD,
			false
		)
		local textW = if compact then -62 else -184
		label(
			row,
			recipe.name,
			UDim2.new(1, textW, 0, titleH),
			UDim2.fromOffset(textX, 6),
			pal.TEXT,
			true,
			16
		)
		label(
			row,
			recipe.text .. (if recipe.done then "  \u{00B7}  Built: 1/1" else ""),
			UDim2.new(1, textW, 0, subH),
			UDim2.fromOffset(textX, 8 + titleH),
			pal.MUTED,
			false,
			14
		)
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, if compact then 1 else 0.5)
		button.Size = UDim2.fromOffset(108, 44)
		button.Position = if compact then UDim2.new(1, -8, 1, -4) else UDim2.new(1, -8, 0.5, 0)
		button.TextColor3 = pal.TEXT
		button.TextScaled = true
		button.TextTruncate = Enum.TextTruncate.AtEnd
		button.Font = F.BOLD
		button.Text = if recipe.done then Strings.t("PARTS_BUILT") else Strings.t("PARTS_BUILD")
		button.BackgroundColor3 = if recipe.done then pal.DISABLED else pal.AMBER
		button.AutoButtonColor = not recipe.done
		button.Parent = row
		local bLimit = Instance.new("UITextSizeConstraint")
		bLimit.MaxTextSize = UiKit.fontSize(15)
		bLimit.MinTextSize = UiKit.MIN_BODY_TEXT
		bLimit.Parent = button
		local buttonCorner = Instance.new("UICorner")
		buttonCorner.CornerRadius = UDim.new(0, 6)
		buttonCorner.Parent = button
		if not recipe.done then
			button.Activated:Connect(function()
				Remotes.get("PartsAction"):FireServer("build", recipe.id)
			end)
		end
		table.insert(focusItems, button)
		if not firstActionControl then
			firstActionControl = button
		end
	end
	for _, slot in Parts.SLOTS do
		order += 1
		local slotParts = Parts.inSlot(slot)
		local ownedInSlot = 0
		for _, sp in slotParts do
			if sp.price == 0 or state.owned[sp.id] == true then
				ownedInSlot += 1
			end
		end
		local header = Instance.new("Frame")
		header.LayoutOrder = order * 100
		header.Size = UDim2.new(1, -8, 0, math.max(26, subH + 6))
		header.BackgroundTransparency = 1
		header.Parent = list
		label(
			header,
			Strings.fmt(
				"PARTS_SLOT_OWNED_FMT",
				string.upper(Parts.SLOT_NAMES[slot] or slot),
				ownedInSlot,
				#slotParts
			),
			UDim2.fromScale(1, 1),
			UDim2.new(),
			pal.GOLD,
			true,
			14
		)
		for i, part in slotParts do
			local iconKey = if IconSheet.hasPart(part.id)
				then IconSheet.keyForPart(part.id)
				else IconSheet.keyForPart(slot)
			local owned = part.price == 0 or state.owned[part.id] == true
			local fitted = state.fitted[slot] == part.id
			local locked = not owned and tier < part.unlockTier
			local unlockText = if locked
				then IconSheet.unlockRequirement(part.unlockTier, Progression, UiKit.money)
				else nil
			local priceText = if part.price <= 0
				then Strings.t("PARTS_STOCK_FREE")
				else UiKit.money(part.price)
			local ownedText = if fitted
				then Strings.t("PARTS_FITTED_OWNED")
				elseif owned then Strings.t("SHOP_OWNED_ONCE")
				else Strings.t("SHOP_OWNED_ZERO")
			local accent = if fitted
				then pal.GREEN
				elseif owned then pal.BLUE
				elseif locked then pal.AMBER
				else pal.GOLD

			local rowHeight = math.max(
				if compact then 112 else 78,
				14 + titleH + subH * 2 + (if compact then 50 else 10)
			)
			local row = Instance.new("Frame")
			row.LayoutOrder = order * 100 + i
			row.Size = UDim2.new(1, -8, 0, rowHeight)
			row.BackgroundColor3 = if fitted
				then pal.ROW_ACTIVE
				elseif owned or locked then pal.CARD
				else pal.ROW
			row.Parent = list
			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 6)
			rowCorner.Parent = row
			local rowStroke = Instance.new("UIStroke")
			rowStroke.Thickness = 1
			rowStroke.Color = accent
			rowStroke.Transparency = if fitted or locked then 0.35 else 0.7
			rowStroke.Parent = row

			local iconPos = if compact then UDim2.fromOffset(8, 8) else UDim2.new(0, 8, 0.5, -22)
			IconSheet.createIconBadge(row, iconKey, iconSize, iconPos, accent, locked)

			local textW = if compact then -62 else -184
			label(
				row,
				part.name,
				UDim2.new(1, textW, 0, titleH),
				UDim2.fromOffset(textX, 6),
				pal.TEXT,
				true,
				16
			)
			label(
				row,
				string.format("%s  \u{00B7}  %s", priceText, ownedText),
				UDim2.new(1, textW, 0, subH),
				UDim2.fromOffset(textX, 7 + titleH),
				if fitted then pal.SUCCESS_TEXT elseif locked then pal.MUTED else pal.GOLD,
				false,
				14
			)
			label(
				row,
				unlockText or part.blurb,
				UDim2.new(1, textW, 0, subH),
				UDim2.fromOffset(textX, 8 + titleH + subH),
				if unlockText then pal.WARN_TEXT else pal.MUTED,
				unlockText ~= nil,
				14
			)

			local button = Instance.new("TextButton")
			button.AnchorPoint = Vector2.new(1, if compact then 1 else 0.5)
			button.Size = UDim2.fromOffset(108, 44)
			button.Position = if compact then UDim2.new(1, -8, 1, -4) else UDim2.new(1, -8, 0.5, 0)
			button.TextColor3 = pal.TEXT
			button.TextScaled = true
			button.TextTruncate = Enum.TextTruncate.AtEnd
			button.Font = F.BOLD
			button.Parent = row
			local bLimit = Instance.new("UITextSizeConstraint")
			bLimit.MaxTextSize = UiKit.fontSize(15)
			bLimit.MinTextSize = UiKit.MIN_BODY_TEXT
			bLimit.Parent = button
			local buttonCorner = Instance.new("UICorner")
			buttonCorner.CornerRadius = UDim.new(0, 6)
			buttonCorner.Parent = button
			if fitted then
				button.Text = Strings.t("PARTS_FITTED")
				button.BackgroundColor3 = pal.DISABLED
				button.AutoButtonColor = false
			elseif owned then
				button.Text = Strings.t("PARTS_FIT")
				button.BackgroundColor3 = pal.BLUE
				button.Activated:Connect(function()
					Remotes.get("PartsAction"):FireServer("fit", part.id)
				end)
			elseif locked then
				button.Text = Strings.t("LOCKED")
				button.BackgroundColor3 = pal.DISABLED
				button.AutoButtonColor = false
				UiKit.wireFeedback(button, "error")
			else
				button.Text = Strings.fmt("PARTS_BUY_FMT", UiKit.money(part.price))
				button.BackgroundColor3 = pal.GREEN
				button.Activated:Connect(function()
					Remotes.get("PartsAction"):FireServer("buy", part.id)
				end)
			end
			table.insert(focusItems, button)
			if not firstActionControl then
				firstActionControl = button
			end
		end
	end
	UiKit.wireFocusOrder(focusItems, 1, false)
	firstFocusControl = firstActionControl or close
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = firstFocusControl or close
	end
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				if frame.Visible then
					render()
				end
			end)
		end
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

player:GetAttributeChangedSignal("BarnKeys"):Connect(render)

Remotes.get("PartsState").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { owned: unknown, fitted: unknown, recipes: unknown, open: unknown }
	if typeof(data.owned) == "table" and typeof(data.fitted) == "table" then
		state = {
			owned = data.owned :: { [string]: boolean },
			fitted = data.fitted :: { [string]: string },
			recipes = if typeof(data.recipes) == "table" then data.recipes :: { RecipeRow } else {},
		}
	end
	if data.open == true then
		frame.Visible = true
	end
	if frame.Visible then
		render()
	end
end)

close.Activated:Connect(function()
	frame.Visible = false
end)

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	title.TextColor3 = pal.GOLD
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	if frame.Visible then
		render()
	end
end

UiKit.onPaletteChanged(applyPalette)

local function applyTextScale()
	titleLimit.MaxTextSize = UiKit.fontSize(22)
	local titleH = math.max(40, UiKit.fontSize(22) + 12)
	title.Size = UDim2.new(1, -60, 0, titleH)
	local listTop = math.max(52, titleH + 12)
	list.Position = UDim2.fromOffset(10, listTop)
	list.Size = UDim2.new(1, -20, 1, -(listTop + 8))
	if frame.Visible then
		render()
	end
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
