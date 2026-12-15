--!strict

local SpawnFootprint = {}

-- Return the configured level shared by the centre and all four corners.
function SpawnFootprint.level(
	sample: (number, number) -> number?,
	x: number,
	z: number,
	half: number,
	levels: { number },
	tolerance: number
): number?
	local centre = sample(x, z)
	if not centre then
		return nil
	end
	local level: number? = nil
	for _, candidate in levels do
		if math.abs(centre - candidate) <= tolerance then
			level = candidate
			break
		end
	end
	if not level then
		return nil
	end
	for _, corner in { { -half, -half }, { half, -half }, { -half, half }, { half, half } } do
		local y = sample(x + corner[1], z + corner[2])
		if not y or math.abs(y - level) > tolerance then
			return nil
		end
	end
	return level
end

return SpawnFootprint
