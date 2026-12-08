--!strict
-- WhiteoutValley (map lane, Session E): the secret snow valley. ColdRoad and FrostRoad are flagged secret, so no map
-- screen shows them or the region. The Frost Gate arch stands at (0, 2640) where the valley begins. Inside: snow
-- pines, a frozen lake that is slippery (PhysicalProperties, attribute IcePad), a lodge with a smoking chimney,
-- snowmen and a steady snowfall. The gate is open; the build lane can hook a key onto the tag FrostGate.
-- Docs: MAP_FUN_PLAN.md ("Whiteout Valley").

local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local WhiteoutValley = {}

local DARK = Color3.fromRGB(44, 46, 52)
local WHITE = Color3.fromRGB(240, 244, 248)
local SNOW = Color3.fromRGB(232, 238, 244)
local PINE = Color3.fromRGB(40, 78, 56)
local ICE = Color3.fromRGB(176, 214, 240)

local LAKE = { x = -220, z = 2950, w = 280, d = 200 }

local function buildGate(map: Instance)
	local gate = Kit.building(map, "Building_FrostGate", "FrostGate", "FrostGate")
	for _, dx in { -17, 17 } do
		Kit.solid(
			gate,
			"GatePillar",
			Vector3.new(4, 18, 4),
			Vector3.new(dx, 9, 2640),
			Color3.fromRGB(110, 114, 122),
			Enum.Material.Slate
		)
		Kit.decor(
			gate,
			"GateSnowCap",
			Vector3.new(5, 1.2, 5),
			Vector3.new(dx, 18.4, 2640),
			WHITE,
			Enum.Material.Snow
		)
	end
	-- The beam is above the road, so it is decor (the road audit works on flat footprints).
	Kit.decor(
		gate,
		"GateBeam",
		Vector3.new(40, 3, 4),
		Vector3.new(0, 19, 2640),
		Color3.fromRGB(96, 100, 108),
		Enum.Material.Slate
	)
	Props.sign(
		gate,
		"GateSign",
		"FROST GATE\nWHITEOUT VALLEY",
		Vector3.new(26, 4.6, 0.3),
		Vector3.new(0, 19, 2637.8),
		Vector3.new(0, 0, -1),
		DARK,
		Color3.fromRGB(150, 210, 255)
	)
	Props.lamp(gate, Vector3.new(-17, 12, 2636))
	Props.lamp(gate, Vector3.new(17, 12, 2636))
	-- Two iron leaves swung open into the valley, a frozen padlock on one, icicles under the beam. Decor only: the
	-- gate stays passable and the FrostGate tag is untouched.
	local IRON = Color3.fromRGB(52, 54, 60)
	local FROST = Color3.fromRGB(196, 226, 244)
	for _, side in { 1, -1 } do
		-- side 1 = the east leaf (hinged at x = 15, reaching toward -x); it opens 70 degrees toward +z.
		local reach = -side
		local swing = CFrame.new(side * 15, 0, 2640) * CFrame.Angles(0, math.rad(70 * side), 0)
		for i = 0, 8 do
			Kit.decor(
				gate,
				"LeafBar",
				Vector3.new(0.4, 13.4, 0.4),
				swing * CFrame.new(reach * (0.4 + i * 1.6), 7.3, 0),
				IRON,
				Enum.Material.Metal
			)
		end
		for _, y in { 0.9, 7.3, 13.7 } do
			Kit.decor(
				gate,
				"LeafRail",
				Vector3.new(13.6, 0.6, 0.6),
				swing * CFrame.new(reach * 6.8, y, 0),
				IRON,
				Enum.Material.Metal
			)
		end
		-- A crust of frost along the top rail.
		Kit.decor(
			gate,
			"LeafFrost",
			Vector3.new(13.6, 0.5, 0.9),
			swing * CFrame.new(reach * 6.8, 14.15, 0),
			FROST,
			Enum.Material.Ice
		)
		if side == 1 then
			-- The frozen lock: chain from the top rail, a padlock in a block of ice.
			local lock = swing * CFrame.new(reach * 13.2, 9.2, 0.5)
			for link = 0, 2 do
				Kit.decor(
					gate,
					"LockChain",
					Vector3.new(0.35, 0.9, 0.2),
					lock * CFrame.new(0, 1.9 + link * 0.7, 0),
					IRON,
					Enum.Material.Metal
				)
			end
			Kit.decor(gate, "LockBody", Vector3.new(1.8, 2.2, 0.9), lock, DARK, Enum.Material.Metal)
			local ice = Kit.decor(
				gate,
				"LockIce",
				Vector3.new(2.8, 3.2, 1.8),
				lock,
				ICE,
				Enum.Material.Glass
			)
			ice.Transparency = 0.35
		end
	end
	local random = Random.new(2640)
	for i = 1, 16 do
		local x = -18 + (i - 0.5) * (36 / 16) + random:NextNumber(-0.3, 0.3)
		local length = random:NextNumber(1.2, 3.4)
		local z = 2640 + (if i % 2 == 0 then 2.1 else -2.1)
		Kit.decor(
			gate,
			"Icicle",
			Vector3.new(0.5, length, 0.5),
			Vector3.new(x, 17.5 - length / 2, z),
			FROST,
			Enum.Material.Ice
		)
		Kit.decor(
			gate,
			"IcicleTip",
			Vector3.new(0.25, length * 0.5, 0.25),
			Vector3.new(x, 17.5 - length - length * 0.25, z),
			FROST,
			Enum.Material.Ice
		)
	end
end

local function pine(props: Folder, at: Vector3, random: Random)
	local scale = random:NextNumber(0.8, 1.5)
	Props.cylinder(
		props,
		"PineTrunk",
		5 * scale,
		1.6 * scale,
		at,
		Color3.fromRGB(80, 62, 48),
		{ collide = true, query = false, shadow = false, material = Enum.Material.Wood }
	)
	for tier = 0, 2 do
		local diameter = (11 - tier * 3) * scale
		Props.cylinder(
			props,
			"PineTier",
			5 * scale,
			diameter,
			at + Vector3.new(0, (4 + tier * 4) * scale, 0),
			if tier == 2 then SNOW else PINE,
			{
				collide = false,
				query = false,
				shadow = false,
				material = if tier == 2 then Enum.Material.Snow else Enum.Material.Grass,
			}
		)
	end
end

local function drift(props: Folder, at: Vector3, random: Random)
	local size = random:NextNumber(8, 18)
	local mound = Kit.mass(
		props,
		"Drift",
		Vector3.new(size, size * 0.3, size * 0.8),
		at + Vector3.new(0, size * 0.05, 0),
		SNOW,
		Enum.Material.Snow
	)
	mound.Shape = Enum.PartType.Ball
	mound.Size = Vector3.new(size, size * 0.3, size * 0.8)
end

local function buildLake(props: Folder)
	local ice = Kit.mass(
		props,
		"FrozenLake",
		Vector3.new(LAKE.w, 0.6, LAKE.d),
		Vector3.new(LAKE.x, 0.3, LAKE.z),
		ICE,
		Enum.Material.Ice
	)
	ice.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.02, 0, 100, 1)
	ice:SetAttribute("IcePad", true)
	Props.sign(
		props,
		"LakeSign",
		"THIN ICE\n(NOT REALLY)",
		Vector3.new(12, 3.4, 0.3),
		Vector3.new(LAKE.x, 5, LAKE.z - LAKE.d / 2 - 8),
		Vector3.new(0, 0, -1),
		Color3.fromRGB(150, 210, 255),
		DARK
	)
	-- Surface cracks, ice-fishing holes and a little shack, all flat decor on the ice (nothing to drive into).
	local random = Random.new(2950)
	local top = 0.65
	for _ = 1, 12 do
		local length = random:NextNumber(14, 34)
		Kit.decor(
			props,
			"IceCrack",
			Vector3.new(length, 0.06, 0.25),
			CFrame.new(
				LAKE.x + random:NextNumber(-LAKE.w / 2 + 20, LAKE.w / 2 - 20),
				top,
				LAKE.z + random:NextNumber(-LAKE.d / 2 + 14, LAKE.d / 2 - 14)
			) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0),
			Color3.fromRGB(236, 246, 255),
			Enum.Material.Glass
		)
	end
	local shack = Vector3.new(LAKE.x + 60, 0, LAKE.z + 30)
	local WOOD = Color3.fromRGB(112, 84, 58)
	Kit.decor(
		props,
		"ShackBody",
		Vector3.new(7, 5, 6),
		shack + Vector3.new(0, 3.1, 0),
		WOOD,
		Enum.Material.WoodPlanks
	)
	Kit.decor(
		props,
		"ShackRoof",
		Vector3.new(8, 0.6, 7),
		shack + Vector3.new(0, 5.9, 0),
		SNOW,
		Enum.Material.Snow
	)
	Kit.decor(
		props,
		"ShackDoor",
		Vector3.new(2, 3.6, 0.3),
		shack + Vector3.new(0, 2.5, -3.1),
		DARK,
		Enum.Material.Wood
	)
	for _, offset in { Vector3.new(-9, 0, -4), Vector3.new(7, 0, -8), Vector3.new(-3, 0, -12) } do
		local hole = Kit.decor(
			props,
			"FishingHole",
			Vector3.new(0.12, 2.4, 2.4),
			CFrame.new(shack + offset + Vector3.new(0, top + 0.02, 0))
				* CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(18, 38, 58),
			Enum.Material.Glass
		)
		hole.Shape = Enum.PartType.Cylinder
		Kit.decor(
			props,
			"HoleBucket",
			Vector3.new(0.9, 1, 0.9),
			shack + offset + Vector3.new(2, top + 0.5, 0.6),
			Color3.fromRGB(176, 60, 48),
			Enum.Material.Metal
		)
	end
end

local function buildLodge(map: Instance)
	local c = Vector3.new(200, 0, 3180)
	if not Kit.free("frost lodge", c, 30) then
		return
	end
	local lodge = Kit.building(map, "Building_FrostLodge", "FrostLodge", "FrostLodge")
	Kit.solid(
		lodge,
		"Cabin",
		Vector3.new(24, 12, 30),
		c + Vector3.new(0, 6, 0),
		Color3.fromRGB(120, 84, 56),
		Enum.Material.Wood
	)
	Kit.solid(
		lodge,
		"Roof",
		Vector3.new(28, 1.2, 34),
		c + Vector3.new(0, 12.6, 0),
		SNOW,
		Enum.Material.Snow
	)
	Kit.solid(
		lodge,
		"Porch",
		Vector3.new(8, 1, 30),
		c + Vector3.new(-16, 0.5, 0),
		Color3.fromRGB(96, 70, 48),
		Enum.Material.WoodPlanks
	)
	local chimney = Props.cylinder(
		lodge,
		"Chimney",
		10,
		3,
		c + Vector3.new(6, 12, 8),
		Color3.fromRGB(110, 70, 52),
		{ collide = true, query = true, material = Enum.Material.Brick }
	)
	Kit.smoke(chimney, 6, 2.4, Color3.fromRGB(210, 210, 214))
	Props.sign(
		lodge,
		"LodgeSign",
		"FROST LODGE",
		Vector3.new(12, 2.6, 0.3),
		c + Vector3.new(-12.2, 9.4, 0),
		Vector3.new(-1, 0, 0),
		Color3.fromRGB(70, 50, 36),
		WHITE
	)
	Props.lamp(lodge, c + Vector3.new(-19, 6, -10))
	Props.lamp(lodge, c + Vector3.new(-19, 6, 10))
end

local function snowman(props: Folder, at: Vector3)
	for i, diameter in { 6, 4.4, 3 } do
		local y = ({ 3, 7.4, 10.6 })[i]
		local ball = Kit.decor(
			props,
			"Snowman",
			Vector3.new(diameter, diameter, diameter),
			at + Vector3.new(0, y, 0),
			WHITE,
			Enum.Material.Snow
		)
		ball.Shape = Enum.PartType.Ball
	end
	Kit.decor(
		props,
		"SnowmanNose",
		Vector3.new(0.4, 0.4, 1.4),
		at + Vector3.new(0, 10.6, -1.8),
		Color3.fromRGB(230, 130, 40),
		nil
	)
end

function WhiteoutValley.build(map: Instance)
	local props = Kit.folder(map, "WhiteoutValley")
	buildGate(map)
	buildLake(props)
	buildLodge(map)
	local avoid = {
		{
			LAKE.x - LAKE.w / 2 - 12,
			LAKE.x + LAKE.w / 2 + 12,
			LAKE.z - LAKE.d / 2 - 12,
			LAKE.z + LAKE.d / 2 + 12,
		},
		{ 60, 260, 3100, 3260 },
	}
	Kit.scatter(70, 61, -680, 680, 2610, 3390, 22, avoid, function(at, random)
		pine(props, at, random)
	end)
	Kit.scatter(24, 62, -680, 680, 2610, 3390, 14, avoid, function(at, random)
		drift(props, at, random)
	end)
	for _, spot in
		{
			Vector3.new(95, 0, 3215),
			Vector3.new(112, 0, 3226),
			Vector3.new(80, 0, 3234),
			Vector3.new(134, 0, 3238),
		}
	do
		if Kit.free("snowman", spot, 16) then
			snowman(props, spot)
		end
	end
	for index, at in
		{
			Vector3.new(-400, 80, 2780),
			Vector3.new(0, 80, 2820),
			Vector3.new(400, 80, 2780),
			Vector3.new(-300, 80, 3120),
			Vector3.new(100, 80, 3180),
			Vector3.new(450, 80, 3200),
		}
	do
		local plate =
			Kit.decor(props, "SnowSource" .. index, Vector3.new(180, 1, 180), at, WHITE, nil)
		plate.Transparency = 1
		Kit.snow(plate, 30)
	end
	CollectionService:AddTag(props, "WhiteoutValley")
end

return WhiteoutValley
