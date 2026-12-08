--!strict
-- Props: small shared builders for decor (map lane). Every prop is anchored, CanTouch false and casts no
-- shadow unless asked; CanCollide and CanQuery default to false (MAP_LANE rule: decor is cheap). Buildings and
-- anything a truck can hit pass collide = true; anything MapAudit must see as a volume passes query = true.
-- Also owns the street lamps: cheap PointLights (capped by MapBudget.MAX_POINT_LIGHTS) that only glow at night.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapBudget = require(ReplicatedStorage.Shared.Config.MapBudget)

local Props = {}

export type PartOptions = {
	collide: boolean?,
	query: boolean?,
	shadow: boolean?,
	material: Enum.Material?,
	transparency: number?,
}

local LAMP_ON = Color3.fromRGB(255, 226, 150)
local LAMP_OFF = Color3.fromRGB(190, 190, 180)
local NIGHT_START = 18.5 -- ClockTime hours
local NIGHT_END = 5.5

local lights: { PointLight } = {}
local heads: { BasePart } = {}
local night: boolean? = nil
local connected = false

function Props.part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	options: PartOptions?
): Part
	local o: PartOptions = options or {}
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = o.material or Enum.Material.SmoothPlastic
	part.Transparency = o.transparency or 0
	part.CanCollide = o.collide == true
	part.CanQuery = o.query == true
	part.CanTouch = false
	part.CastShadow = o.shadow == true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- An upright cylinder: height along Y, diameter across.
function Props.cylinder(
	parent: Instance,
	name: string,
	height: number,
	diameter: number,
	base: Vector3,
	color: Color3,
	options: PartOptions?
): Part
	local part = Props.part(
		parent,
		name,
		Vector3.new(height, diameter, diameter),
		CFrame.new(base.X, base.Y + height / 2, base.Z) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		options
	)
	part.Shape = Enum.PartType.Cylinder
	return part
end

-- A flat sign with real text. `outward` is the horizontal direction the text faces.
function Props.sign(
	parent: Instance,
	name: string,
	text: string,
	size: Vector3,
	position: Vector3,
	outward: Vector3,
	background: Color3,
	textColor: Color3
): Part
	local part = Props.part(
		parent,
		name,
		size,
		CFrame.lookAt(position, position + outward),
		background,
		{ material = Enum.Material.SmoothPlastic }
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0
	gui.Parent = part
	-- A thin inset border, then the words with breathing room and a soft outline, so a sign reads as a made thing and
	-- the letters never touch the edge. One look for every sign in the world.
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.Parent = gui
	local border = Instance.new("UIStroke")
	border.Color = textColor
	border.Transparency = 0.55
	border.Thickness = 2
	border.Parent = frame
	local inset = Instance.new("UIPadding")
	inset.PaddingTop = UDim.new(0.14, 0)
	inset.PaddingBottom = UDim.new(0.14, 0)
	inset.PaddingLeft = UDim.new(0.04, 0)
	inset.PaddingRight = UDim.new(0.04, 0)
	inset.Parent = frame
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = textColor
	label.TextScaled = true
	label.TextWrapped = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeColor3 = background
	label.TextStrokeTransparency = 0.7
	label.Parent = frame
	return part
end

local function isNightTime(): boolean
	local t = Lighting.ClockTime
	return t >= NIGHT_START or t < NIGHT_END
end

local function refresh(force: boolean)
	local n = isNightTime()
	if not force and n == night then
		return
	end
	night = n
	for i, light in lights do
		light.Enabled = n
		local head = heads[i]
		head.Material = if n then Enum.Material.Neon else Enum.Material.SmoothPlastic
		head.Color = if n then LAMP_ON else LAMP_OFF
	end
end

function Props.lampCount(): number
	return #lights
end

-- A lamp post at `position` (ground level). Returns false when the light budget is used up.
function Props.lamp(parent: Instance, position: Vector3): boolean
	if #lights >= MapBudget.MAX_POINT_LIGHTS then
		return false
	end
	local dark = Color3.fromRGB(55, 58, 62)
	Props.cylinder(parent, "LampPole", 10, 0.7, position, dark, { collide = true })
	local head = Props.part(
		parent,
		"LampHead",
		Vector3.new(2, 0.6, 2),
		CFrame.new(position.X, position.Y + 10.3, position.Z),
		LAMP_OFF
	)
	local light = Instance.new("PointLight")
	light.Range = 26
	light.Brightness = 1.6
	light.Color = LAMP_ON
	light.Shadows = false
	light.Enabled = night == true
	light.Parent = head
	table.insert(lights, light)
	table.insert(heads, head)
	return true
end

-- Lamps follow Lighting.ClockTime (LightingService moves it): on from 18:30 to 05:30. Only reacts when the
-- day/night state flips, so it costs nothing in between.
function Props.startNightLights()
	if connected then
		return
	end
	connected = true
	Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
		refresh(false)
	end)
	refresh(true)
end

return Props
