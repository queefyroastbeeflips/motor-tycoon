--!strict
-- Route panel (BUILD_QUEUE_V2 V2-2), read only. The server sends the parts of the last stripped wreck, with every
-- price and recipe already worked out. The "Parts" button stays hidden until the first list arrives, so with the
-- partRarity flag off a player never sees any of this.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local PartRoutes = require(Shared:WaitForChild("Config"):WaitForChild("PartRoutes"))
local ShopCardHelper = require(script.Parent:WaitForChild("ShopCardHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local function rarityColors(): { Color3 }
	local pal = UiKit.PALETTE
	return {
		pal.MUTED,
		pal.SUCCESS_TEXT,
		pal.INFO_TEXT,
		pal.WARN_TEXT,
		pal.GOLD,
	}
end

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "RouteUi"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 2
gui.Parent = playerGui

local function make(className: string, props: { [string]: any }, parent: Instance): any
	local object = Instance.new(className)
	for key, value in props do
		(object :: any)[key] = value
	end
	object.Parent = parent
	return object
end

local function round(target: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, target)
end

local openButton: TextButton = make("TextButton", {
	Name = "RoutesButton",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 30),
	Size = UDim2.fromOffset(80, 44),
	BackgroundColor3 = UiKit.PALETTE.BLUE,
	TextColor3 = UiKit.PALETTE.TEXT,
	TextScaled = true,
	TextWrapped = true,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Font = F.BOLD,
	Text = Strings.t("ROUTES_BUTTON"),
	Visible = false,
}, gui)
round(openButton, 8)
UiKit.wireFeedback(openButton, "click")
local openLimit: UITextSizeConstraint = make(
	"UITextSizeConstraint",
	{ MinTextSize = UiKit.MIN_BODY_TEXT, MaxTextSize = UiKit.fontSize(18) },
	openButton
)
do
	local sizeConn: RBXScriptConnection? = nil
	local function layoutOpen()
		local camera = Workspace.CurrentCamera
		local short = camera ~= nil and camera.ViewportSize.Y < 500
		if short then
			openButton.AnchorPoint = Vector2.new(1, 0)
			openButton.Position = UDim2.new(1, -14, 0, 206)
		else
			openButton.AnchorPoint = Vector2.new(1, 0.5)
			openButton.Position = UDim2.new(1, -14, 0.5, 30)
		end
	end
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutOpen)
		end
		layoutOpen()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

local backdrop: Frame = make("Frame", {
	Name = "ModalBackdrop",
	Size = UDim2.fromScale(1, 1),
	BackgroundColor3 = UiKit.PALETTE.INK,
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	Active = true,
	Selectable = false,
	Visible = false,
	ZIndex = 4,
}, gui)

local frame: Frame = make("Frame", {
	Name = "RoutePanel",
	BackgroundColor3 = UiKit.PALETTE.INK,
	Visible = false,
	ZIndex = 5,
}, gui)
round(frame, 10)
local frameStroke: UIStroke = make("UIStroke", {
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Color = UiKit.PALETTE.GOLD,
	Thickness = 1.5,
	Transparency = 0.35,
}, frame)
UiKit.fit(frame, 520, 420)

local titleLabel: TextLabel = make("TextLabel", {
	Size = UDim2.new(1, -70, 0, 28),
	Position = UDim2.fromOffset(12, 6),
	BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextColor3 = UiKit.PALETTE.GOLD,
	TextScaled = true,
	Font = F.BOLD,
	Text = Strings.t("ROUTES_TITLE"),
}, frame)
local titleLimit: UITextSizeConstraint = make(
	"UITextSizeConstraint",
	{ MinTextSize = UiKit.MIN_BODY_TEXT, MaxTextSize = UiKit.fontSize(20) },
	titleLabel
)
local subLabel: TextLabel = make("TextLabel", {
	Size = UDim2.new(1, -70, 0, 20),
	Position = UDim2.fromOffset(12, 36),
	BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
	TextTruncate = Enum.TextTruncate.AtEnd,
	TextColor3 = UiKit.PALETTE.MUTED,
	TextScaled = true,
	Font = F.REGULAR,
	Text = Strings.t("ROUTES_SUB"),
}, frame)
local subLimit: UITextSizeConstraint = make(
	"UITextSizeConstraint",
	{ MinTextSize = UiKit.MIN_BODY_TEXT, MaxTextSize = UiKit.fontSize(15) },
	subLabel
)

local close: TextButton = make("TextButton", {
	Name = "Close",
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.new(1, -52, 0, 6),
	BackgroundColor3 = UiKit.PALETTE.RED,
	TextColor3 = UiKit.PALETTE.TEXT,
	Font = F.BOLD,
	TextScaled = true,
	TextWrapped = true,
	Text = "X",
}, frame)
round(close, 8)
local closeLimit: UITextSizeConstraint = make(
	"UITextSizeConstraint",
	{ MinTextSize = UiKit.MIN_BODY_TEXT, MaxTextSize = UiKit.fontSize(20) },
	close
)
UiKit.wireFeedback(close, "click")
close.NextSelectionUp = close
close.NextSelectionDown = close
close.NextSelectionLeft = close
close.NextSelectionRight = close

local list: ScrollingFrame = make("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -70),
	Position = UDim2.fromOffset(10, 62),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Selectable = false,
}, frame)
ShopCardHelper.connectScrollIntoView(list, false, 8)
make("UIPadding", { PaddingBottom = UDim.new(0, 12) }, list)
make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local function routeLineHeight(): number
	return math.max(18, UiKit.fontSize(UiKit.TYPE_SCALE.BODY) + 4)
end

local function line(parent: Instance, order: number, text: string, color: Color3, bold: boolean?)
	local lineH = routeLineHeight()
	make("TextLabel", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, lineH),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextColor3 = color,
		TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY),
		Font = if bold then F.BOLD else F.REGULAR,
		Text = text,
	}, parent)
end

local lastRows: { PartRoutes.Row } = {}

local function render(rows: { PartRoutes.Row })
	lastRows = rows
	local pal = UiKit.PALETTE
	local rColors = rarityColors()
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local lineH = routeLineHeight()
	if #rows == 0 then
		local emptyCard = make("Frame", {
			Name = "EmptyRoutesCard",
			LayoutOrder = 1,
			Size = UDim2.new(1, -8, 0, math.max(56, lineH * 2 + 20)),
			BackgroundColor3 = pal.ROW,
		}, list)
		round(emptyCard, 6)
		make("TextLabel", {
			Name = "EmptyText",
			Size = UDim2.new(1, -16, 1, -8),
			Position = UDim2.fromOffset(8, 4),
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextYAlignment = Enum.TextYAlignment.Center,
			TextWrapped = true,
			TextColor3 = pal.MUTED,
			TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY),
			Font = F.BOLD,
			Text = Strings.t("ROUTES_EMPTY"),
		}, emptyCard)
		return
	end
	local cardH = math.max(64, lineH * 3 + 12)
	for order, row in rows do
		local card = make("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, cardH),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = pal.ROW,
		}, list)
		round(card, 6)
		make("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
		}, card)
		make(
			"UIListLayout",
			{ Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder },
			card
		)
		line(card, 1, PartRoutes.nameplate(row), rColors[row.rarity] or rColors[1], true)
		line(
			card,
			2,
			string.format(
				"Sell %s | Refine about %s (%s)",
				UiKit.money(row.sell),
				UiKit.money(row.refine),
				row.yields
			),
			pal.TEXT
		)
		line(
			card,
			3,
			if #row.neededFor > 0
				then "Needed for: " .. table.concat(row.neededFor, ", ")
				else "No recipe uses this",
			pal.MUTED
		)
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	backdrop.BackgroundColor3 = pal.INK
	openButton.BackgroundColor3 = pal.BLUE
	openButton.TextColor3 = pal.TEXT
	frame.BackgroundColor3 = pal.INK
	frameStroke.Color = pal.GOLD
	titleLabel.TextColor3 = pal.GOLD
	subLabel.TextColor3 = pal.MUTED
	close.BackgroundColor3 = pal.RED
	close.TextColor3 = pal.TEXT
	if frame.Visible then
		render(lastRows)
	end
end

UiKit.onPaletteChanged(applyPalette)

local function applyTextScale()
	openLimit.MaxTextSize = UiKit.fontSize(18)
	titleLimit.MaxTextSize = UiKit.fontSize(20)
	subLimit.MaxTextSize = UiKit.fontSize(15)
	closeLimit.MaxTextSize = UiKit.fontSize(20)
	local scaleMult = if UiKit.textScale() > 1.1 then 1.8 else 1
	local titleH = math.max(
		28,
		math.floor(UiKit.fontSize(20) * (if UiKit.textScale() > 1.1 then 1.4 else 1) + 6)
	)
	local subH = math.max(20, math.floor(UiKit.fontSize(15) * scaleMult + 6))
	titleLabel.Size = UDim2.new(1, -70, 0, titleH)
	subLabel.Size = UDim2.new(1, -70, 0, subH)
	subLabel.Position = UDim2.fromOffset(12, 8 + titleH)
	local listTop = 8 + titleH + subH + 6
	list.Position = UDim2.fromOffset(10, listTop)
	list.Size = UDim2.new(1, -20, 1, -(listTop + 8))
	if frame.Visible then
		render(lastRows)
	end
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return close
end)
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
		if UserInputService.GamepadEnabled or restoreTarget ~= nil then
			task.defer(function()
				if
					not frame.Visible
					and (
						GuiService.SelectedObject == nil
						or GuiService.SelectedObject:IsDescendantOf(frame)
					)
				then
					if
						restoreTarget
						and restoreTarget.Parent
						and restoreTarget:IsDescendantOf(playerGui)
					then
						GuiService.SelectedObject = restoreTarget
					elseif openButton.Visible and UserInputService.GamepadEnabled then
						GuiService.SelectedObject = openButton
					end
				end
			end)
		end
	end
end)
openButton.Activated:Connect(function()
	if not frame.Visible and #lastRows == 0 then
		render(lastRows)
	end
	frame.Visible = not frame.Visible
end)
close.Activated:Connect(function()
	frame.Visible = false
end)

Remotes.get("PartRoutes").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local rows = (payload :: { rows: unknown }).rows
	if typeof(rows) ~= "table" then
		return
	end
	render(rows :: { PartRoutes.Row })
	openButton.Visible = true
end)
