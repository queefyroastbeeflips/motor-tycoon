-- Route panel (BUILD_QUEUE_V2 V2-2), read only. The server sends the parts of the last stripped wreck, with every
-- price and recipe already worked out. The "Parts" button stays hidden until the first list arrives, so with the
-- partRarity flag off a player never sees any of this.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local PartRoutes = require(Shared:WaitForChild("Config"):WaitForChild("PartRoutes"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local P = UiKit.PALETTE
local F = UiKit.FONTS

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

local function round(target: Instance, radius: number)
	make("UICorner", { CornerRadius = UDim.new(0, radius) }, target)
end

local openButton = make("TextButton", {
	Name = "RoutesButton",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -10, 0.5, 30),
	Size = UDim2.fromOffset(80, 44),
	BackgroundColor3 = Color3.fromRGB(60, 80, 120),
	TextColor3 = Color3.new(1, 1, 1),
	TextScaled = true,
	Font = Enum.Font.GothamBold,
	Text = Strings.t("ROUTES_BUTTON"),
	Visible = false,
}, gui)
round(openButton, 8)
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

local frame = make("Frame", {
	Name = "RoutePanel",
	BackgroundColor3 = P.INK,
	Visible = false,
}, gui)
round(frame, 10)
make("UIStroke", {
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	Color = P.GOLD,
	Thickness = 1.5,
	Transparency = 0.35,
}, frame)
UiKit.fit(frame, 520, 420)

make("TextLabel", {
	Size = UDim2.new(1, -70, 0, 28),
	Position = UDim2.fromOffset(12, 6),
	BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.new(1, 1, 1),
	TextScaled = true,
	Font = Enum.Font.GothamBold,
	Text = Strings.t("ROUTES_TITLE"),
}, frame)
make("TextLabel", {
	Size = UDim2.new(1, -24, 0, 18),
	Position = UDim2.fromOffset(12, 36),
	BackgroundTransparency = 1,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(170, 175, 190),
	TextScaled = true,
	Font = Enum.Font.Gotham,
	Text = Strings.t("ROUTES_SUB"),
}, frame)

local close = make("TextButton", {
	Name = "Close",
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.new(1, -52, 0, 6),
	BackgroundColor3 = P.RED,
	TextColor3 = P.TEXT,
	TextScaled = true,
	Text = "X",
}, frame)
round(close, 8)
UiKit.wireFeedback(close, "click")

local list = make("ScrollingFrame", {
	Size = UDim2.new(1, -20, 1, -68),
	Position = UDim2.fromOffset(10, 60),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 6,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
	Selectable = false,
}, frame)
make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local function line(parent: Instance, y: number, text: string, color: Color3, bold: boolean?)
	make("TextLabel", {
		Size = UDim2.new(1, -16, 0, 18),
		Position = UDim2.fromOffset(8, y),
		BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = color,
		TextSize = UiKit.fontSize(UiKit.TYPE_SCALE.BODY),
		Font = if bold then F.BOLD else F.REGULAR,
		Text = text,
	}, parent)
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
			Size = UDim2.new(1, -8, 0, 62),
			BackgroundColor3 = Color3.fromRGB(46, 49, 58),
		}, list)
		round(card, 6)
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
