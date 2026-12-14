--!strict
-- UiTheme: Centralized Motor Tycoon industrial glass design system.
-- Provides shared colors, typography, elevation strokes, top amber accent bars,
-- smooth hover/press feedback, and optional 2D icon asset slots.

local TweenService = game:GetService("TweenService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local UiTheme = {}

UiTheme.COLOR = {
	-- Surfaces
	PanelBg = Color3.fromRGB(22, 26, 34),
	PanelBgAlt = Color3.fromRGB(28, 33, 44),
	CardBg = Color3.fromRGB(34, 40, 52),
	CardBgHover = Color3.fromRGB(42, 49, 64),
	InputBg = Color3.fromRGB(18, 21, 28),
	TrackBg = Color3.fromRGB(46, 53, 68),
	Divider = Color3.fromRGB(72, 82, 102),

	-- Brand / Accents
	Amber = Color3.fromRGB(255, 196, 54),
	Orange = Color3.fromRGB(242, 126, 36),
	BorderSubtle = Color3.fromRGB(96, 108, 130),

	-- Semantic Actions
	Primary = Color3.fromRGB(44, 178, 98),
	PrimaryHover = Color3.fromRGB(58, 198, 114),
	Secondary = Color3.fromRGB(54, 68, 92),
	Danger = Color3.fromRGB(186, 56, 56),
	Warning = Color3.fromRGB(224, 152, 42),
	Mud = Color3.fromRGB(182, 124, 58),
	Disabled = Color3.fromRGB(56, 62, 74),

	-- Text
	TextPrimary = Color3.fromRGB(246, 248, 252),
	TextSecondary = Color3.fromRGB(174, 184, 202),
	TextMuted = Color3.fromRGB(128, 138, 156),
	TextDark = Color3.fromRGB(20, 24, 32),

	-- Tier Pills
	Tier1 = Color3.fromRGB(148, 160, 180),
	Tier2 = Color3.fromRGB(242, 184, 58),
	Tier3 = Color3.fromRGB(244, 122, 44),
}

UiTheme.RADIUS = {
	Panel = 14,
	Card = 10,
	Button = 8,
	Pill = 999,
	Bar = 6,
}

UiTheme.FONT = {
	Display = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	Body = Enum.Font.GothamMedium,
	Subtle = Enum.Font.Gotham,
}

-- Paste uploaded Roblox image asset IDs ("rbxassetid://...") here once uploaded via Asset Manager.
-- Empty strings automatically fall back to clean text/glyph badges with zero broken images.
UiTheme.ICONS = {
	-- HUD & Nav
	Coin = "",
	Backpack = "",
	Truck = "",
	Menu = "",
	Garage = "",
	Quests = "",
	Settings = "",
	Pin = "",
	-- Tools & Props (rendered directly from Blender 5.3 low-poly meshes + flat vectors)
	CuttingTorch = "",
	PlasmaCutter = "",
	HydraulicShear = "",
	DemolitionRig = "",
	IndustrialShredder = "",
	WreckingCrane = "",
	HandCart = "",
	MetalDetector = "",
	WinchRope = "",
	SteelCable = "",
	HeavyWinch = "",
	ScrapSortingBin = "",
	MillersSupplyCrate = "",
	-- Vehicles (rendered directly from assets/meshes/cars low-poly OBJs)
	HeavyPickup = "",
	Offroad4x4 = "",
	TowTruck = "",
	MudCrawler = "",
	UtilityTrailer = "",
	Flatbed = "",
	-- Yard Machines (rendered directly from Blender 5.3 low-poly meshes)
	Crusher = "",
	DismantleBay = "",
	Shredder = "",
	MetalPress = "",
	SortingConveyor = "",
	RestorationBench = "",
	-- Salvageable & Restorable Parts (rendered directly from Blender 5.3 low-poly meshes)
	V8EngineBlock = "",
	TransmissionBox = "",
	SalvageCarDoor = "",
	CarHoodPanel = "",
	ExhaustMuffler = "",
	CopperWireSpool = "",
	-- Vehicle Accessories & Upgrades (rendered directly from Blender 5.3 low-poly meshes)
	HeavyBullBar = "",
	RoofLightBar = "",
	WinchBumper = "",
	ChromeExhaustStacks = "",
	HeadacheTowRack = "",
	SpareTireCarrier = "",
	-- Scrapyard Core & Shop Equipment (rendered directly from Blender 5.3 low-poly meshes)
	WeighbridgeScale = "",
	SalvageSortTable = "",
	PartsWashTank = "",
	EngineHoistCherryPicker = "",
	BatteryChargingStation = "",
	-- Garage Heavy Machinery & Shop Equipment (rendered directly from Blender 5.3 low-poly meshes)
	YardForklift = "",
	TireChangerMachine = "",
	EngineDynoStand = "",
	HydraulicFloorJack = "",
	TowDollyTrailer = "",
	WheelBalancerMachine = "",
	-- Salvage Yard Storage & Showroom/Auction Display (rendered directly from Blender 5.3 low-poly meshes)
	CrushedCarCubeStack = "",
	SalvageEngineRack = "",
	IndustrialDumpsterBin = "",
	PropaneTankCage = "",
	CarShowroomTurntable = "",
	AuctioneerPodium = "",
	-- Frontier Outpost & Yard Utilities (rendered directly from Blender 5.3 low-poly meshes)
	PortableGeneratorSkid = "",
	FuelBowserTrailer = "",
	ScrapBalerMachine = "",
	OilWasteTank = "",
	AirWaterTower = "",
	SecurityFloodlightPole = "",
	-- Coastal, Logging & Desert Mining Landmarks/Machinery (rendered directly from Blender 5.3 low-poly meshes)
	SunkenBoatHull = "",
	DocksideWinchHoist = "",
	SawmillBandSaw = "",
	WoodChipperTrailer = "",
	FireLookoutCabin = "",
	QuarryConveyorBelt = "",
	OreCartOnRails = "",
	OilPumpjackRig = "",
}

local TWEEN_FAST = TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function UiTheme.markStyled(object: Instance)
	object:SetAttribute("NoAutoSkin", true)
end

function UiTheme.corner(parent: GuiObject, radius: number): UICorner
	local c = parent:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
	return c
end

function UiTheme.stroke(
	parent: GuiObject,
	color: Color3,
	thickness: number?,
	transparency: number?
): UIStroke
	local s = parent:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color
	s.Thickness = thickness or 1.25
	s.Transparency = transparency or 0.55
	s.Parent = parent
	return s
end

function UiTheme.accentTopBar(parent: GuiObject, height: number?): Frame
	local existing = parent:FindFirstChild("AccentTopBar")
	if existing and existing:IsA("Frame") then
		return existing
	end
	local bar = Instance.new("Frame")
	bar.Name = "AccentTopBar"
	bar.BorderSizePixel = 0
	bar.Size = UDim2.new(1, 0, 0, height or 3)
	bar.Position = UDim2.fromOffset(0, 0)
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	bar.ZIndex = parent.ZIndex + 2
	UiTheme.markStyled(bar)
	bar.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(UiTheme.COLOR.Amber, UiTheme.COLOR.Orange)
	grad.Parent = bar
	return bar
end

type PanelOptions = { accent: boolean?, radius: number?, transparency: number? }

function UiTheme.stylePanel(panel: GuiObject, options: PanelOptions?)
	local opts: PanelOptions = options or {}
	UiTheme.markStyled(panel)
	panel.BackgroundColor3 = UiTheme.COLOR.PanelBg
	panel.BackgroundTransparency = if opts.transparency ~= nil then opts.transparency else 0.06
	panel.BorderSizePixel = 0
	UiTheme.corner(panel, opts.radius or UiTheme.RADIUS.Panel)
	UiTheme.stroke(panel, UiTheme.COLOR.BorderSubtle, 1.25, 0.52)

	local grad = panel:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(218, 222, 232))
	grad.Parent = panel

	if opts.accent ~= false then
		panel.ClipsDescendants = true
		UiTheme.accentTopBar(panel, 3)
	end
end

function UiTheme.styleCard(card: GuiObject, radius: number?)
	UiTheme.markStyled(card)
	card.BackgroundColor3 = UiTheme.COLOR.CardBg
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	UiTheme.corner(card, radius or UiTheme.RADIUS.Card)
	UiTheme.stroke(card, UiTheme.COLOR.BorderSubtle, 1, 0.68)
end

function UiTheme.attachButtonFeedback(button: GuiButton)
	if button:GetAttribute("HasThemeFeedback") then
		return
	end
	button:SetAttribute("HasThemeFeedback", true)
	local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = button

	local function to(value: number)
		if UiKit.reducedMotion() then
			scale.Scale = 1
		else
			TweenService:Create(scale, TWEEN_FAST, { Scale = value }):Play()
		end
	end

	button.MouseEnter:Connect(function()
		to(1.03)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.95)
	end)
	button.MouseButton1Up:Connect(function()
		to(1)
	end)
end

function UiTheme.styleButton(
	button: GuiButton,
	variant: "primary" | "secondary" | "danger" | "ghost" | "amber" | "disabled"?
)
	local kind = variant or "secondary"
	UiTheme.markStyled(button)
	button.BorderSizePixel = 0
	button.AutoButtonColor = false
	UiTheme.corner(button, UiTheme.RADIUS.Button)

	local bg = UiTheme.COLOR.Secondary
	local fg = UiTheme.COLOR.TextPrimary
	local strokeColor = UiTheme.COLOR.BorderSubtle
	local strokeTrans = 0.58

	if kind == "primary" then
		bg = UiTheme.COLOR.Primary
		strokeColor = Color3.fromRGB(130, 238, 170)
		strokeTrans = 0.55
	elseif kind == "amber" then
		bg = UiTheme.COLOR.PanelBgAlt
		fg = UiTheme.COLOR.Amber
		strokeColor = UiTheme.COLOR.Amber
		strokeTrans = 0.32
	elseif kind == "danger" then
		bg = UiTheme.COLOR.Danger
		strokeColor = Color3.fromRGB(240, 120, 120)
		strokeTrans = 0.55
	elseif kind == "ghost" then
		bg = UiTheme.COLOR.CardBg
		fg = UiTheme.COLOR.TextSecondary
		strokeColor = UiTheme.COLOR.BorderSubtle
		strokeTrans = 0.65
	elseif kind == "disabled" then
		bg = UiTheme.COLOR.Disabled
		fg = UiTheme.COLOR.TextMuted
		strokeColor = UiTheme.COLOR.BorderSubtle
		strokeTrans = 0.78
	end

	button.BackgroundColor3 = bg
	if button:IsA("TextButton") then
		button.TextColor3 = fg
		button.Font = UiTheme.FONT.Heading
	end
	UiTheme.stroke(button, strokeColor, 1.2, strokeTrans)
	UiTheme.attachButtonFeedback(button)
end

function UiTheme.divider(parent: Instance, name: string?): Frame
	local line = Instance.new("Frame")
	line.Name = name or "Divider"
	line.BorderSizePixel = 0
	line.BackgroundColor3 = UiTheme.COLOR.Divider
	line.BackgroundTransparency = 0.55
	UiTheme.markStyled(line)
	line.Parent = parent
	return line
end

-- Creates either an ImageLabel (when an rbxassetid is configured in UiTheme.ICONS) or a crisp glyph badge.
function UiTheme.icon(
	parent: Instance,
	iconKey: string,
	fallbackGlyph: string,
	sizePx: number,
	color: Color3?
): GuiObject
	local assetId = (UiTheme.ICONS :: any)[iconKey]
	if typeof(assetId) == "string" and assetId ~= "" then
		local img = Instance.new("ImageLabel")
		img.Name = "Icon_" .. iconKey
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromOffset(sizePx, sizePx)
		img.Image = assetId
		img.ScaleType = Enum.ScaleType.Fit
		UiTheme.markStyled(img)
		img.Parent = parent
		return img
	end

	local badge = Instance.new("TextLabel")
	badge.Name = "Icon_" .. iconKey
	badge.BackgroundTransparency = 1
	badge.Size = UDim2.fromOffset(sizePx, sizePx)
	badge.Font = UiTheme.FONT.Display
	badge.Text = fallbackGlyph
	badge.TextColor3 = color or UiTheme.COLOR.Amber
	badge.TextScaled = true
	UiTheme.markStyled(badge)
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = math.max(12, math.floor(sizePx * 0.78))
	limit.Parent = badge
	badge.Parent = parent
	return badge
end

return UiTheme
