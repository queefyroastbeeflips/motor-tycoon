--!strict
-- Wheel meshes (tyre with tread, five-spoke rim, brake disc). GEOMETRY is from tools/art/mesh_bounds.py on assets/meshes/parts
-- (wheel-local: axis X, spokes on the -X face; a MeshPart pivots at its bounding-box centre).
-- IDS is filled in by hand after the owner imports part_Tyre.obj, part_Rim.obj and part_Brake.obj in Studio.
-- Until Tyre has an id, or while Flags.wheelMeshes is off, the plain cylinder wheel is used unchanged.
local WheelMeshes = {}

WheelMeshes.IDS = {} :: { [string]: string }

WheelMeshes.LOOK = {
	Tyre = { color = { 26, 26, 30 }, material = "Rubber" },
	Rim = { color = { 184, 190, 200 }, material = "Metal" },
	Brake = { color = { 76, 76, 82 }, material = "Metal" },
} :: { [string]: { color: { number }, material: string } }

WheelMeshes.GEOMETRY = {
	Tyre = { size = { 1.00, 3.00, 3.00 }, center = { 0.00, 0.00, 0.00 } },
	Rim = { size = { 0.90, 1.80, 1.80 }, center = { -0.15, 0.00, 0.00 } },
	Brake = { size = { 0.08, 1.56, 1.56 }, center = { 0.16, 0.00, 0.00 } },
} :: { [string]: { size: { number }, center: { number } } }

-- Parts to build: { { name, id, size, center, color, material } } sorted by name, or nil when the tyre has no id.
function WheelMeshes.parts(): {
	{
		name: string,
		id: string,
		size: { number },
		center: { number },
		color: { number },
		material: string,
	}
}?
	local tyre = WheelMeshes.IDS.Tyre
	if not tyre or tyre == "" then
		return nil
	end
	local list = {}
	for name, id in WheelMeshes.IDS do
		local g, look = WheelMeshes.GEOMETRY[name], WheelMeshes.LOOK[name]
		if g and look and id ~= "" then
			table.insert(
				list,
				{
					name = name,
					id = id,
					size = g.size,
					center = g.center,
					color = look.color,
					material = look.material,
				}
			)
		end
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	return list
end

-- Which way the rim faces: the spokes are modelled on the -X face, so a wheel on the +X side turns half a circle.
function WheelMeshes.yaw(side: number): number
	return if side > 0 then math.pi else 0
end

return WheelMeshes
