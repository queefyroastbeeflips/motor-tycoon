--!strict
-- Roads (builder): turns the data in Config/Roads into Parts (map lane M1).
-- One straight = one long flat Part, plus one round cap Part at each joint so curves have no gaps and a
-- thin centre line on highways (not collidable, not queryable). Every road Part carries Surface and RoadId.
-- Gray asphalt for highways, brown dirt for shortcuts (Surface = "Dirt", the future grip hook).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)

local Roads = {}

local ASPHALT_COLOR = Color3.fromRGB(78, 80, 84)
local DIRT_COLOR = Color3.fromRGB(121, 88, 56)
local LINE_COLOR = Color3.fromRGB(235, 200, 70)

-- Dirt tops sit this much below asphalt so a trail that meets a highway goes under it (no z-fighting).
local DIRT_DROP = 0.05

local function roadY(seg: RoadsConfig.Segment): number
	return if seg.surface == "Dirt" then -DIRT_DROP else 0
end

local function styleRoadPart(part: BasePart, seg: RoadsConfig.Segment)
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CanTouch = false
	part.CastShadow = false
	part.Material = seg.material
		or (if seg.surface == "Dirt" then Enum.Material.Ground else Enum.Material.Asphalt)
	part.Color = seg.color or (if seg.surface == "Dirt" then DIRT_COLOR else ASPHALT_COLOR)
	part:SetAttribute("Surface", seg.surface)
	part:SetAttribute("RoadId", seg.roadId)
end

local function addCap(folder: Folder, seg: RoadsConfig.Segment, at: Vector3, name: string)
	local cap = Instance.new("Part")
	cap.Name = name
	cap.Shape = Enum.PartType.Cylinder
	-- A cylinder's axis is its X axis; rotate it to stand upright.
	cap.Size = Vector3.new(RoadsConfig.THICKNESS, seg.width, seg.width)
	cap.CFrame = CFrame.new(at.X, at.Y + roadY(seg), at.Z) * CFrame.Angles(0, 0, math.pi / 2)
	styleRoadPart(cap, seg)
	cap.Parent = folder
end

-- Builds every road under `parent`. Returns the number of Parts made.
function Roads.build(parent: Instance): number
	local folder = Instance.new("Folder")
	folder.Name = "Roads"
	folder.Parent = parent

	local count = 0
	local index = 0
	for _, seg in RoadsConfig.segments() do
		index += 1
		local delta = seg.b - seg.a
		local length = delta.Magnitude
		if length < 0.5 then
			continue
		end
		local mid = (seg.a + seg.b) / 2 + Vector3.new(0, roadY(seg), 0)
		local look = CFrame.lookAt(mid, mid + delta)

		local part = Instance.new("Part")
		part.Name = string.format("Road_%s_%d", seg.roadId, index)
		part.Size = Vector3.new(seg.width, RoadsConfig.THICKNESS, length)
		part.CFrame = look
		styleRoadPart(part, seg)
		part.Parent = folder
		count += 1

		addCap(folder, seg, seg.b, string.format("Cap_%s_%d", seg.roadId, index))
		count += 1

		if seg.kind == "Highway" then
			local line = Instance.new("Part")
			line.Name = string.format("Line_%s_%d", seg.roadId, index)
			line.Anchored = true
			line.CanCollide = false
			line.CanQuery = false
			line.CanTouch = false
			line.CastShadow = false
			line.Material = Enum.Material.SmoothPlastic
			line.Color = LINE_COLOR
			line.Size = Vector3.new(0.5, 0.05, length)
			line.CFrame = look * CFrame.new(0, RoadsConfig.ROAD_TOP + 0.03, 0)
			line.Parent = folder
			count += 1
		end
	end
	return count
end

return Roads
