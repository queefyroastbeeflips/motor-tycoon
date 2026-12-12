--!strict
-- Minimap (docs/LAUNCH_SPECS.md L5): the corner map's numbers and its one piece of maths. North-up (+Z is up the
-- screen, the same as MapScreen), centred on the player. Pure so the projection is tested.
local Minimap = {}

Minimap.SIZE_PC = 170 -- pixels, the circle's diameter
Minimap.SIZE_PHONE = 120
Minimap.RANGE = 300 -- studs from the centre to the rim; wrecks further away are not drawn
Minimap.MAX_DOTS = 30
Minimap.STEP = 0.2 -- seconds between updates (5 a second)
Minimap.RIM = 7 -- pixels: things beyond the range (yard, dealer, goal, truck) sit this far inside the rim

function Minimap.diameter(width: number, height: number, touch: boolean): number
	if touch or width < 700 or height < 500 then
		return Minimap.SIZE_PHONE
	end
	return Minimap.SIZE_PC
end

-- Where a point dx, dz studs from the player goes, in pixels from the centre (+x right, +y down), for a circle of
-- `size` pixels. Points outside the range are pulled onto the rim (`onRim` = true) so a far goal still shows its
-- direction.
function Minimap.place(dx: number, dz: number, size: number): (number, number, boolean)
	local radiusPx = size / 2
	local scale = radiusPx / Minimap.RANGE
	local px, py = dx * scale, -dz * scale
	local distance = math.sqrt(px * px + py * py)
	local limit = radiusPx - Minimap.RIM
	if distance > limit and distance > 0 then
		local k = limit / distance
		return px * k, py * k, true
	end
	return px, py, false
end

-- The arrow's rotation in degrees for a look direction (x, z): 0 = north (+Z), clockwise.
function Minimap.heading(lookX: number, lookZ: number): number
	return math.deg(math.atan2(lookX, lookZ))
end

-- The nearest points within the range, at most MAX_DOTS, closest first. Each point is { dx, dz, ... }.
function Minimap.nearest<T>(points: { T }, distanceOf: (T) -> number): { T }
	local inRange: { { item: T, d: number } } = {}
	for _, p in points do
		local d = distanceOf(p)
		if d <= Minimap.RANGE then
			table.insert(inRange, { item = p, d = d })
		end
	end
	table.sort(inRange, function(a, b)
		return a.d < b.d
	end)
	local out: { T } = {}
	for i = 1, math.min(#inRange, Minimap.MAX_DOTS) do
		out[i] = inRange[i].item
	end
	return out
end

return Minimap
