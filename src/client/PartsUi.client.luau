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
gui.DisplayOrder = 5 -- over the HUD: on phones the Yard / Codex / Paint row covered the title
gui.Parent = playerGui

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local IconSheet = require(script.Parent:WaitForChild("IconSheet"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local P = UiKit.PALETTE
local F = UiKit.FONTS

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(520, 420)
frame.BackgroundColor3 = P.INK
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 520, 420)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	for _, d in frame:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and d.Name ~= "Close" then
			return d
		end
	end
	return frame:FindFirstChild("Close") :: GuiObject?
end)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 40)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Font = Enum.Font.GothamBold
title.Text = Strings.t("PARTS_TITLE")
title.Parent = frame

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -50, 0, 4)
close.BackgroundColor3 = P.RED
close.TextColor3 = P.TEXT
close.TextScaled = true
close.Text = Strings.t("CLOSE")
close.Parent = frame
close.Activated:Connect(function()
	frame.Visible = false
end)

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
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list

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
	limit.MaxTextSize = maxTextSize or 16
	limit.MinTextSize = UiKit.MIN_READABLE_TEXT
	limit.Parent = l
	return l
end

local function render()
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
	-- Upgrades built from wreck parts (flag recipes; the server sends no rows while it is off). Shown first.
	local keyValue = player:GetAttribute("BarnKeys")
	if typeof(keyValue) == "number" then
		local badge = Instance.new("Frame")
		badge.LayoutOrder = 0
		badge.Size = UDim2.new(1, -8, 0, if compact then 52 else 40)
		badge.BackgroundColor3 = if keyValue > 0
			then Color3.fromRGB(62, 52, 40)
			else Color3.fromRGB(44, 46, 54)
		badge.Parent = list
		local badgeCorner = Instance.new("UICorner")
		badgeCorner.CornerRadius = UDim.new(0, 6)
		badgeCorner.Parent = badge
		label(
			badge,
			Strings.fmt("PARTS_KEYS", keyValue),
			UDim2.new(1, -16, 0.5, 0),
			UDim2.fromOffset(8, 2),
			if keyValue > 0 then P.GOLD else P.TEXT,
			true,
			15
		)
		label(
			badge,
			Strings.t("PARTS_KEYS_HINT"),
			UDim2.new(1, -16, 0.5, -4),
			UDim2.new(0, 8, 0.5, 2),
			P.TEXT,
			false,
			13
		)
	end
	for i, recipe in state.recipes do
		local rowHeight = if compact then 100 else 64
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, rowHeight)
		row.BackgroundColor3 = if recipe.done
			then Color3.fromRGB(38, 52, 44)
			else Color3.fromRGB(62, 52, 40)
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
			if recipe.done then P.GREEN else P.GOLD,
			false
		)
		local textW = if compact then -62 else -184
		label(
			row,
			recipe.name,
			UDim2.new(1, textW, 0, 20),
			UDim2.fromOffset(textX, 6),
			P.TEXT,
			true,
			16
		)
		label(
			row,
			recipe.text .. (if recipe.done then "  \u{00B7}  Built: 1/1" else ""),
			UDim2.new(1, textW, 0, 18),
			UDim2.fromOffset(textX, 28),
			Color3.fromRGB(215, 200, 170),
			false,
			13
		)
		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, if compact then 1 else 0.5)
		button.Size = UDim2.fromOffset(108, 44)
		button.Position = if compact then UDim2.new(1, -8, 1, -4) else UDim2.new(1, -8, 0.5, 0)
		button.TextColor3 = P.TEXT
		button.TextScaled = true
		button.Font = F.BOLD
		button.Text = if recipe.done then Strings.t("PARTS_BUILT") else Strings.t("PARTS_BUILD")
		button.BackgroundColor3 = if recipe.done then P.DISABLED else Color3.fromRGB(170, 110, 40)
		button.AutoButtonColor = not recipe.done
		button.Parent = row
		local bLimit = Instance.new("UITextSizeConstraint")
		bLimit.MaxTextSize = 15
		bLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
		bLimit.Parent = button
		local buttonCorner = Instance.new("UICorner")
		buttonCorner.CornerRadius = UDim.new(0, 6)
		buttonCorner.Parent = button
		if not recipe.done then
			button.Activated:Connect(function()
				Remotes.get("PartsAction"):FireServer("build", recipe.id)
			end)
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
		header.Size = UDim2.new(1, -8, 0, 26)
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
			P.GOLD,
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
				then P.GREEN
				elseif owned then P.BLUE
				elseif locked then P.AMBER
				else P.GOLD

			local rowHeight = if compact then 108 else 76
			local row = Instance.new("Frame")
			row.LayoutOrder = order * 100 + i
			row.Size = UDim2.new(1, -8, 0, rowHeight)
			row.BackgroundColor3 = if fitted
				then Color3.fromRGB(40, 68, 52)
				elseif owned then Color3.fromRGB(40, 48, 62)
				elseif locked then Color3.fromRGB(36, 38, 48)
				else P.ROW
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
				UDim2.new(1, textW, 0, 20),
				UDim2.fromOffset(textX, 6),
				P.TEXT,
				true,
				16
			)
			label(
				row,
				string.format("%s  \u{00B7}  %s", priceText, ownedText),
				UDim2.new(1, textW, 0, 18),
				UDim2.fromOffset(textX, 27),
				if fitted then P.GREEN elseif locked then P.MUTED else P.GOLD,
				false,
				13
			)
			label(
				row,
				unlockText or part.blurb,
				UDim2.new(1, textW, 0, 16),
				UDim2.fromOffset(textX, 46),
				if unlockText then P.AMBER else P.MUTED,
				unlockText ~= nil,
				12
			)

			local button = Instance.new("TextButton")
			button.AnchorPoint = Vector2.new(1, if compact then 1 else 0.5)
			button.Size = UDim2.fromOffset(108, 44)
			button.Position = if compact then UDim2.new(1, -8, 1, -4) else UDim2.new(1, -8, 0.5, 0)
			button.TextColor3 = P.TEXT
			button.TextScaled = true
			button.Font = F.BOLD
			button.Parent = row
			local bLimit = Instance.new("UITextSizeConstraint")
			bLimit.MaxTextSize = 15
			bLimit.MinTextSize = UiKit.MIN_READABLE_TEXT
			bLimit.Parent = button
			local buttonCorner = Instance.new("UICorner")
			buttonCorner.CornerRadius = UDim.new(0, 6)
			buttonCorner.Parent = button
			if fitted then
				button.Text = Strings.t("PARTS_FITTED")
				button.BackgroundColor3 = P.DISABLED
				button.AutoButtonColor = false
			elseif owned then
				button.Text = Strings.t("PARTS_FIT")
				button.BackgroundColor3 = P.BLUE
				button.Activated:Connect(function()
					Remotes.get("PartsAction"):FireServer("fit", part.id)
				end)
			elseif locked then
				button.Text = Strings.t("LOCKED")
				button.BackgroundColor3 = P.DISABLED
				button.AutoButtonColor = false
				UiKit.wireFeedback(button, "error")
			else
				button.Text = Strings.fmt("PARTS_BUY_FMT", UiKit.money(part.price))
				button.BackgroundColor3 = P.GREEN
				button.Activated:Connect(function()
					Remotes.get("PartsAction"):FireServer("buy", part.id)
				end)
			end
		end
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = close
	end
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

if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		if frame.Visible then
			render()
		end
	end)
end
