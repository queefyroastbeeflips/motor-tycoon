--!strict
-- Ground: the flat ground under the whole map (map lane M1, Ground v2 in Session E).
--   * 500 x 8 x 500 collidable plates, top at y = 0 (the level every hub, yard and wreck already uses). Where a pit or
--     gorge is cut (Regions.HOLES) the plate is split into pieces around the hole.
--   * one thin colour overlay per region (not collidable, not queryable) so regions read at a glance; its Surface
--     attribute says what the ground is ("Mud", "Sand", "Snow", "Rock") for the build lane's grip hook.
-- No Terrain voxels: Parts are version controlled and cheap. Each plate is its own streamable Part.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Regions = require(ReplicatedStorage.Shared.Config.Regions)

local Ground = {}

local TILE = 500
local THICKNESS = 8
local OVERLAY_THICKNESS = 0.1

type Rect = { minX: number, maxX: number, minZ: number, maxZ: number }

-- `rect` with every hole cut out: up to four pieces per hole.
local function cut(rect: Rect, holes: { Rect }): { Rect }
	local pieces: { Rect } = { rect }
	for _, hole in holes do
		local nextPieces: { Rect } = {}
		for _, r in pieces do
			if
				hole.maxX <= r.minX
				or hole.minX >= r.maxX
				or hole.maxZ <= r.minZ
				or hole.minZ >= r.maxZ
			then
				table.insert(nextPieces, r)
				continue
			end
			if hole.minX > r.minX then
				table.insert(
					nextPieces,
					{ minX = r.minX, maxX = hole.minX, minZ = r.minZ, maxZ = r.maxZ }
				)
			end
			if hole.maxX < r.maxX then
				table.insert(
					nextPieces,
					{ minX = hole.maxX, maxX = r.maxX, minZ = r.minZ, maxZ = r.maxZ }
				)
			end
			local x0, x1 = math.max(r.minX, hole.minX), math.min(r.maxX, hole.maxX)
			if hole.minZ > r.minZ then
				table.insert(nextPieces, { minX = x0, maxX = x1, minZ = r.minZ, maxZ = hole.minZ })
			end
			if hole.maxZ < r.maxZ then
				table.insert(nextPieces, { minX = x0, maxX = x1, minZ = hole.maxZ, maxZ = r.maxZ })
			end
		end
		pieces = nextPieces
	end
	return pieces
end

function Ground.build(parent: Instance): Folder
	local folder = Instance.new("Folder")
	folder.Name = "Ground"
	folder.Parent = parent

	local map = Regions.MAP
	local columns = math.ceil((map.maxX - map.minX) / TILE)
	local rows = math.ceil((map.maxZ - map.minZ) / TILE)
	local base = Regions.WILDERNESS
	local holes = Regions.HOLES :: { Rect }
	for ix = 0, columns - 1 do
		for iz = 0, rows - 1 do
			local tile: Rect = {
				minX = map.minX + ix * TILE,
				maxX = map.minX + (ix + 1) * TILE,
				minZ = map.minZ + iz * TILE,
				maxZ = map.minZ + (iz + 1) * TILE,
			}
			for k, piece in cut(tile, holes) do
				local plate = Instance.new("Part")
				plate.Name = if k == 1
					then string.format("Plate_%d_%d", ix, iz)
					else string.format("Plate_%d_%d_%d", ix, iz, k)
				plate.Anchored = true
				plate.Size =
					Vector3.new(piece.maxX - piece.minX, THICKNESS, piece.maxZ - piece.minZ)
				plate.Position = Vector3.new(
					(piece.minX + piece.maxX) / 2,
					-THICKNESS / 2,
					(piece.minZ + piece.maxZ) / 2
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
	end

	for _, region in Regions.list do
		local area: Rect = {
			minX = region.center.X - region.width / 2,
			maxX = region.center.X + region.width / 2,
			minZ = region.center.Z - region.depth / 2,
			maxZ = region.center.Z + region.depth / 2,
		}
		for k, piece in cut(area, holes) do
			local overlay = Instance.new("Part")
			overlay.Name = if k == 1
				then "RegionGround_" .. region.id
				else string.format("RegionGround_%s_%d", region.id, k)
			overlay.Anchored = true
			overlay.CanCollide = false
			overlay.CanQuery = false
			overlay.CanTouch = false
			overlay.CastShadow = false
			overlay.Size =
				Vector3.new(piece.maxX - piece.minX, OVERLAY_THICKNESS, piece.maxZ - piece.minZ)
			overlay.Position = Vector3.new(
				(piece.minX + piece.maxX) / 2,
				OVERLAY_THICKNESS / 2,
				(piece.minZ + piece.maxZ) / 2
			)
			overlay.Material = region.groundMaterial
			overlay.Color = region.groundColor
			overlay.TopSurface = Enum.SurfaceType.Smooth
			overlay:SetAttribute("RegionId", region.id)
			if region.surface then
				overlay:SetAttribute("Surface", region.surface)
			end
			overlay.Parent = folder
		end
	end

	return folder
end

return Ground
