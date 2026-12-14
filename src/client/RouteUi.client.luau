-- Route panel (BUILD_QUEUE_V2 V2-2), read only. The server sends the parts of the last stripped wreck, with every
-- price and recipe already worked out. The "Parts" button stays hidden until the first list arrives, so with the
-- partRarity flag off a player never sees any of this.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local PartRoutes = require(Shared:WaitForChild("Config"):WaitForChild("PartRoutes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local RARITY_COLORS = {
	Color3.fromRGB(190, 192, 198),
	Color3.fromRGB(110, 210, 120),
	Color3.fromRGB(90, 160, 250),
	Color3.fromRGB(190, 120, 240),
	Color3.fromRGB(245, 195, 60),
}

local gui = Instance.new("ScreenGui")
gui.Name = "RouteUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function make(className: string, props: { [string]: any }, parent: Instance): any
	local object = Instance.new(className)
	for key, value in props do
		(object :: any)[key] = value
	end
	object.Parent = parent
	return object
end

local openButton = make("TextButton", {
	Name = "RoutesButton",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 30),
	Size = UDim2.fromOffset(84, 44),
	TextScaled = true,
	Text = "Parts",
	Visible = false,
}, gui)
UiTheme.styleButton(openButton, "secondary")

local frame = make("Frame", {
	Name = "RoutePanel",
	Visible = false,
}, gui)
UiTheme.stylePanel(frame, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
UiKit.fit(frame, 520, 420)

local heading = make("TextLabel", {
	Size = UDim2.new(1, -74, 0, 30),
	Position = UDim2.fromOffset(16, 10),
	BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = UiTheme.COLOR.Amber,
	TextScaled = true,
	Font = UiTheme.FONT.Display,
	Text = "LAST WRECK'S PARTS",
}, frame)
UiTheme.markStyled(heading)
local sub = make("TextLabel", {
	Size = UDim2.new(1, -28, 0, 18),
	Position = UDim2.fromOffset(16, 42),
	BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = UiTheme.COLOR.TextSecondary,
	TextScaled = true,
	Font = UiTheme.FONT.Body,
	Text = "Preview only. You were already paid in materials.",
}, frame)
UiTheme.markStyled(sub)

local close = make("TextButton", {
	Name = "Close",
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.new(1, -54, 0, 10),
	TextScaled = true,
	Text = "X",
}, frame)
UiTheme.styleButton(close, "danger")

local list = make("ScrollingFrame", {
	Size = UDim2.new(1, -24, 1, -74),
	Position = UDim2.fromOffset(12, 66),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	ScrollBarImageColor3 = UiTheme.COLOR.Amber,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Selectable = false,
}, frame)
UiTheme.markStyled(list)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local function line(parent: Instance, y: number, text: string, color: Color3, bold: boolean?)
	local lbl = make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 18),
		Position = UDim2.fromOffset(10, y),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = color,
		TextSize = 14,
		Font = if bold then UiTheme.FONT.Heading else UiTheme.FONT.Body,
		Text = text,
	}, parent)
	UiTheme.markStyled(lbl)
end

local function render(rows: { PartRoutes.Row })
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	for order, row in rows do
		local card = make("Frame", {
			LayoutOrder = order,
			Size = UDim2.new(1, -8, 0, 64),
		}, list)
		UiTheme.styleCard(card, UiTheme.RADIUS.Card)
		line(
			card,
			4,
			PartRoutes.nameplate(row),
			RARITY_COLORS[row.rarity] or RARITY_COLORS[1],
			true
		)
		line(
			card,
			22,
			string.format(
				"Sell %s | Refine about %s (%s)",
				UiKit.money(row.sell),
				UiKit.money(row.refine),
				row.yields
			),
			Color3.new(1, 1, 1)
		)
		line(
			card,
			40,
			if #row.neededFor > 0
				then "Needed for: " .. table.concat(row.neededFor, ", ")
				else "No recipe uses this",
			Color3.fromRGB(170, 175, 190)
		)
	end
end

UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	return close
end)
openButton.Activated:Connect(function()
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
