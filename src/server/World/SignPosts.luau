--!strict
-- SignPosts (map lane M7 and M6): road signs with distances along the loop highway, the Radio Rosa static sign and
-- the blank map square marker. Each is one Atomic Model "Building_Sign_<name>" under Map.Buildings: a thin solid pole
-- (audited against roads) and a board that faces the road. Distances are flat studs to the destination times 0.28
-- metres per stud (docs/WORLD_LAYOUT.md), rounded to ten metres, listing the three nearest places that are more
-- than 120 studs away. Signs sit 22 studs from the road centre line on the side that stays clear of other roads.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RoadsConfig = require(ReplicatedStorage.Shared.Config.Roads)
local Props = require(script.Parent.Props)

local SignPosts = {}

local METRES_PER_STUD = 0.28
local SIDE_OFFSET = 22
local MIN_DISTANCE = 120

local DESTINATIONS = {
	{ name = "WESTFIELD", x = 0, z = -84 },
	{ name = "TOWN SQUARE", x = 170, z = 80 },
	{ name = "SPEEDWAY", x = 560, z = -250 },
	{ name = "IRONWORKS", x = 780, z = 1020 },
	{ name = "PINE RIDGE", x = -400, z = 1335 },
	{ name = "LAKE RUST", x = -350, z = 775 },
}

-- Control point indices of LoopHighway that get a sign, in loop order.
local LOOP_SIGN_INDICES = { 2, 5, 7, 9, 12, 15, 18, 21 }

local DARK = Color3.fromRGB(44, 46, 52)
local GREEN = Color3.fromRGB(34, 96, 60)
local WHITE = Color3.fromRGB(236, 234, 226)

local function snapAxis(v: Vector3): Vector3
	if math.abs(v.X) >= math.abs(v.Z) then
		return Vector3.new(if v.X >= 0 then 1 else -1, 0, 0)
	end
	return Vector3.new(0, 0, if v.Z >= 0 then 1 else -1)
end

local function post(
	buildings: Instance,
	name: string,
	position: Vector3,
	outward: Vector3,
	text: string,
	background: Color3,
	textColor: Color3,
	size: Vector3
)
	local model = Instance.new("Model")
	model.Name = "Building_Sign_" .. name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	CollectionService:AddTag(model, "RoadSign")
	model.Parent = buildings
	Props.part(
		model,
		"Pole",
		Vector3.new(0.8, 10, 0.8),
		CFrame.new(position.X, 5, position.Z),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	local board = Props.sign(
		model,
		"Board",
		text,
		size,
		Vector3.new(position.X, 9.5, position.Z) + outward * 0.7,
		outward,
		background,
		textColor
	)
	board.CanCollide = false
	board.CanQuery = false
	board.CastShadow = false
end

local function distanceText(x: number, z: number): string
	local list = {}
	for _, destination in DESTINATIONS do
		local dx, dz = destination.x - x, destination.z - z
		local studs = math.sqrt(dx * dx + dz * dz)
		if studs > MIN_DISTANCE then
			table.insert(list, { name = destination.name, studs = studs })
		end
	end
	table.sort(list, function(a, b)
		return a.studs < b.studs
	end)
	local lines = {}
	for i = 1, math.min(3, #list) do
		local metres = math.floor(list[i].studs * METRES_PER_STUD / 10 + 0.5) * 10
		table.insert(lines, string.format("%s  %d m", list[i].name, metres))
	end
	return table.concat(lines, "\n")
end

function SignPosts.build(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local loop = RoadsConfig.get("LoopHighway")
	if loop then
		local points = loop.points
		for _, index in LOOP_SIGN_INDICES do
			local point, before, after = points[index], points[index - 1], points[index + 1]
			if point and before and after then
				local tangent = (after - before) * Vector3.new(1, 0, 1)
				local normal = Vector3.new(-tangent.Z, 0, tangent.X).Unit
				local placed = false
				for _, side in { 1, -1 } do
					local position = point + normal * SIDE_OFFSET * side
					local clearance = RoadsConfig.clearance(Vector3.new(position.X, 0, position.Z))
					if clearance >= 8 then
						-- The board faces the road: opposite of the side we stand on, snapped to an axis.
						local outward = snapAxis(-normal * side)
						post(
							buildings,
							"Loop" .. index,
							position,
							outward,
							distanceText(point.X, point.Z),
							GREEN,
							WHITE,
							Vector3.new(16, 7, 0.5)
						)
						placed = true
						break
					end
				end
				if not placed then
					warn("[SignPosts] no clear side for loop point " .. index)
				end
			end
		end
	end

	-- Radio Rosa's sign beside the highway in the north (map story): the static starts here.
	post(
		buildings,
		"RadioStatic",
		Vector3.new(0, 0, 1370),
		Vector3.new(0, 0, -1),
		"RADIO ROSA\n88.1 FM\nSTATIC AHEAD",
		DARK,
		Color3.fromRGB(255, 214, 120),
		Vector3.new(11, 6, 0.5)
	)

	-- The blank square on the map screen has a marker out in the open: nothing yet, and it says so.
	post(
		buildings,
		"BlankSquare",
		Vector3.new(1250, 0, -250),
		Vector3.new(-1, 0, 0),
		"NOTHING HERE.\nYET.",
		WHITE,
		DARK,
		Vector3.new(10, 5, 0.5)
	)
end

return SignPosts
