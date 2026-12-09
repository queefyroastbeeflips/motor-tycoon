--!strict
-- ShowPads (map lane, LANE_WORKLIST "Update 2.5 / Map", UPDATE25_AND_3_SPECS A5): the six Car Show pads in Town
-- Square. A row of six numbered bays on the north side of the square, between the benches, facing the fountain.
-- Props only: each pad is a flat tagged part ("ShowPad", attribute PadId 1..6; the part's position and size are the
-- parking box) so the build lane can run the show without touching the map. The slabs do not collide, so a car
-- simply rests on the paving.

local CollectionService = game:GetService("CollectionService")

local Props = require(script.Parent.Props)
local TownSquare = require(script.Parent.TownSquare)

local ShowPads = {}

ShowPads.COUNT = 6
ShowPads.PITCH = 6.4
ShowPads.Z_OFFSET = 21 -- from the square's centre, north of the flower beds
ShowPads.SIZE = Vector3.new(5.6, 0.12, 9.6)

local SLAB = Color3.fromRGB(46, 48, 56)
local PAINT = Color3.fromRGB(246, 246, 240)
local GOLD = Color3.fromRGB(255, 205, 60)

-- Centre of pad `index` (1 = west end).
function ShowPads.centre(index: number): Vector3
	local c = TownSquare.CENTER
	return Vector3.new(
		c.X + (index - (ShowPads.COUNT + 1) / 2) * ShowPads.PITCH,
		0.26,
		c.Z + ShowPads.Z_OFFSET
	)
end

local function decor(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		parent,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = false, query = false, shadow = false, material = material }
	)
end

function ShowPads.build(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local folder = Instance.new("Folder")
	folder.Name = "ShowPads"
	folder.Parent = props
	local size = ShowPads.SIZE
	for index = 1, ShowPads.COUNT do
		local at = ShowPads.centre(index)
		local slab = decor(folder, "ShowPad", size, at, SLAB, Enum.Material.Asphalt)
		slab:SetAttribute("PadId", index)
		CollectionService:AddTag(slab, "ShowPad")
		-- White bay lines down both long sides and a gold line across the back.
		for _, side in { -1, 1 } do
			decor(
				folder,
				"PadLine",
				Vector3.new(0.25, 0.04, size.Z - 0.6),
				at + Vector3.new(side * (size.X / 2 - 0.2), 0.08, 0),
				PAINT,
				Enum.Material.SmoothPlastic
			)
		end
		decor(
			folder,
			"PadBackLine",
			Vector3.new(size.X - 0.4, 0.04, 0.3),
			at + Vector3.new(0, 0.08, size.Z / 2 - 0.3),
			GOLD,
			Enum.Material.SmoothPlastic
		)
		-- A numbered post at the back, facing the fountain (south).
		local postBase = at + Vector3.new(0, 0, size.Z / 2 + 0.6)
		decor(
			folder,
			"PadPost",
			Vector3.new(0.4, 3.2, 0.4),
			postBase + Vector3.new(0, 1.6, 0),
			SLAB,
			Enum.Material.Metal
		)
		local plate = Props.sign(
			folder,
			"PadNumber",
			tostring(index),
			Vector3.new(1.8, 1.8, 0.2),
			postBase + Vector3.new(0, 3.6, -0.1),
			Vector3.new(0, 0, -1),
			GOLD,
			SLAB
		)
		plate.CanCollide = false
		plate.CanQuery = false
	end
end

return ShowPads
