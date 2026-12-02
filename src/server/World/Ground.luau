--!strict
-- Ground: the flat ground under the whole 3000 x 3000 map (map lane M1).
--   * 36 collidable plates, 500 x 8 x 500, top at y = 0 (the level every hub, yard and wreck already uses)
--   * one thin colour overlay per region (not collidable, not queryable) so regions read at a glance
-- No Terrain voxels: Parts are version controlled and cheap. Each plate is its own streamable Part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Shared.Config.Regions)

local Ground = {}

local TILE = 500
local THICKNESS = 8
local OVERLAY_THICKNESS = 0.1

function Ground.build(parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Ground"
	folder.Parent = parent

	local map = Regions.MAP
	local columns = math.ceil((map.maxX - map.minX) / TILE)
	local rows = math.ceil((map.maxZ - map.minZ) / TILE)
	local base = Regions.WILDERNESS
	for ix = 0, columns - 1 do
		for iz = 0, rows - 1 do
			local plate = Instance.new("Part")
			plate.Name = string.format("Plate_%d_%d", ix, iz)
			plate.Anchored = true
			plate.Size = Vector3.new(TILE, THICKNESS, TILE)
			plate.Position = Vector3.new(
				map.minX + (ix + 0.5) * TILE,
				-THICKNESS / 2,
				map.minZ + (iz + 0.5) * TILE
			)
			plate.Material = base.groundMaterial
			plate.Color = base.groundColor
			plate.TopSurface = Enum.SurfaceType.Smooth
			plate.BottomSurface = Enum.SurfaceType.Smooth
			plate.CanTouch = false
			plate.CastShadow = false
			plate:SetAttribute("Surface", "Grass")
			plate.Parent = folder
		end
	end

	for _, region in Regions.list do
		local overlay = Instance.new("Part")
		overlay.Name = "RegionGround_" .. region.id
		overlay.Anchored = true
		overlay.CanCollide = false
		overlay.CanQuery = false
		overlay.CanTouch = false
		overlay.CastShadow = false
		overlay.Size = Vector3.new(region.width, OVERLAY_THICKNESS, region.depth)
		overlay.Position = Vector3.new(region.center.X, OVERLAY_THICKNESS / 2, region.center.Z)
		overlay.Material = region.groundMaterial
		overlay.Color = region.groundColor
		overlay.TopSurface = Enum.SurfaceType.Smooth
		overlay:SetAttribute("RegionId", region.id)
		overlay.Parent = folder
	end

	return folder
end

return Ground
