--!strict
-- EdgeRidge (map lane art pass): the ground ends in a straight line at the map edge and beyond it is blue haze, so
-- the world read as a slab on nothing. This adds a flat apron of rock round all four sides and two rows of stepped
-- mountains standing on it: a low front row close to the edge and a tall, snowy back row behind. The mountains are
-- solid (cylinder layers, overlapping) so a truck that drives off the map meets a wall of rock instead of falling into
-- the void. Nothing here is inside Regions.MAP, so no road or region can touch it. Under Map.Props.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Shared.Config.Regions)

local EdgeRidge = {}

local APRON = 700
local ROCKS = {
	Color3.fromRGB(96, 94, 98),
	Color3.fromRGB(118, 106, 96),
	Color3.fromRGB(88, 100, 94),
	Color3.fromRGB(130, 116, 100),
}
local SNOW = Color3.fromRGB(240, 244, 248)
local FOOT = Color3.fromRGB(70, 92, 66)

local function layer(
	parent: Instance,
	height: number,
	diameter: number,
	base: Vector3,
	color: Color3,
	material: Enum.Material
)
	local part = Instance.new("Part")
	part.Name = "Ridge"
	part.Anchored = true
	part.Size = Vector3.new(height, diameter, diameter)
	part.CFrame = CFrame.new(base.X, base.Y + height / 2, base.Z) * CFrame.Angles(0, 0, math.pi / 2)
	part.Shape = Enum.PartType.Cylinder
	part.Color = color
	part.Material = material
	part.CanCollide = true
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
end

local function mountain(
	parent: Instance,
	x: number,
	z: number,
	height: number,
	width: number,
	rng: Random
)
	local rock = ROCKS[rng:NextInteger(1, #ROCKS)]
	local steps = 13
	for i = 0, steps - 1 do
		local t = i / steps
		local snowy = height > 170 and i >= steps - 4
		-- Each step is a little off-centre so the silhouette is not a perfect wedding cake.
		local ox, oz = rng:NextNumber(-0.04, 0.04) * width, rng:NextNumber(-0.04, 0.04) * width
		layer(
			parent,
			height / steps + 0.5,
			width * (1 - t) ^ 1.25 + 8,
			Vector3.new(x + ox, -2 + height / steps * i, z + oz),
			if snowy then SNOW else rock:Lerp(Color3.fromRGB(200, 200, 205), t * 0.35),
			if snowy then Enum.Material.Snow else Enum.Material.Slate
		)
	end
end

local function apron(parent: Instance)
	local m = Regions.MAP
	local slabs = {
		{
			cx = m.minX - APRON / 2,
			cz = (m.minZ + m.maxZ) / 2,
			sx = APRON,
			sz = m.maxZ - m.minZ + APRON * 2,
		},
		{
			cx = m.maxX + APRON / 2,
			cz = (m.minZ + m.maxZ) / 2,
			sx = APRON,
			sz = m.maxZ - m.minZ + APRON * 2,
		},
		{ cx = (m.minX + m.maxX) / 2, cz = m.minZ - APRON / 2, sx = m.maxX - m.minX, sz = APRON },
		{ cx = (m.minX + m.maxX) / 2, cz = m.maxZ + APRON / 2, sx = m.maxX - m.minX, sz = APRON },
	}
	for _, s in slabs do
		local part = Instance.new("Part")
		part.Name = "Apron"
		part.Anchored = true
		part.Size = Vector3.new(s.sx, 4, s.sz)
		part.Position = Vector3.new(s.cx, -2, s.cz)
		part.Color = FOOT
		part.Material = Enum.Material.Grass
		part.CastShadow = false
		part.CanTouch = false
		part.CanQuery = false
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = parent
	end
end

-- Walks a rectangle `offset` studs outside the map and calls place at every `spacing`.
local function ring(offset: number, spacing: number, place: (number, number) -> ())
	local m = Regions.MAP
	local x0, x1, z0, z1 = m.minX - offset, m.maxX + offset, m.minZ - offset, m.maxZ + offset
	local x = x0
	while x <= x1 do
		place(x, z0)
		place(x, z1)
		x += spacing
	end
	local z = z0 + spacing
	while z < z1 do
		place(x0, z)
		place(x1, z)
		z += spacing
	end
end

function EdgeRidge.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "EdgeRidge"
	apron(folder)
	local rng = Random.new(2400)
	-- Front row: low and wide, overlapping so it makes a continuous wall.
	ring(110, 140, function(x, z)
		mountain(
			folder,
			x + rng:NextNumber(-25, 25),
			z + rng:NextNumber(-25, 25),
			rng:NextNumber(55, 110),
			rng:NextNumber(190, 260),
			rng
		)
	end)
	-- Back row: tall and snowy, further out and spaced wider.
	ring(330, 230, function(x, z)
		mountain(
			folder,
			x + rng:NextNumber(-60, 60),
			z + rng:NextNumber(-60, 60),
			rng:NextNumber(150, 280),
			rng:NextNumber(330, 460),
			rng
		)
	end)
	folder.Parent = props
end

return EdgeRidge
