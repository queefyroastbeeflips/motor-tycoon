--!strict
-- OldSmokey (map lane, Session E): the smelter volcano. A stepped cone of 40 basalt tiers (5 studs each) at
-- (2000, 600), 300 studs across at the base and 200 high, with a glowing crater, smoke, lava flows and steam vents.
-- SmokeyRoad spirals up it 1.6 laps at about 9 percent (data in Config/Roads.luau, Roads.VOLCANO), flush against the
-- steps. At the foot, to the south, stands the Old Smokey Smelter.
-- Tiers are collidable but invisible to raycasts, so the road audit and ground raycasts ignore them.
-- Docs: MAP_FUN_PLAN.md ("Old Smokey").

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local OldSmokey = {}

local DARK = Color3.fromRGB(44, 46, 52)
local LAVA = Color3.fromRGB(255, 104, 28)

local function tierColor(k: number): Color3
	if k % 8 == 7 then
		return Color3.fromRGB(120, 54, 40) -- a rust-red band every eighth tier
	end
	local t = k / 39
	return Color3.fromRGB(46 + 34 * t, 42 + 20 * t, 42 + 12 * t)
end

local function buildCone(props: Folder)
	local v = Roads.VOLCANO
	for k = 0, 39 do
		local radius = v.baseR - k * v.tier
		Props.cylinder(
			props,
			"Tier" .. k,
			v.tier,
			radius * 2,
			Vector3.new(v.x, k * v.tier, v.z),
			tierColor(k),
			{
				collide = true,
				query = false,
				shadow = false,
				material = Enum.Material.Basalt,
			}
		)
	end
	-- The crater: a lava disc inside the top tier's rim, a smoke plume and a glowing ring of cracks.
	local top = v.height
	Props.cylinder(props, "Lava", 0.4, 150, Vector3.new(v.x, top, v.z), LAVA, {
		collide = false,
		query = false,
		shadow = false,
		material = Enum.Material.Neon,
	})
	local plume =
		Kit.decor(props, "Plume", Vector3.new(10, 2, 10), Vector3.new(v.x, top + 4, v.z), DARK, nil)
	plume.Transparency = 1
	Kit.smoke(plume, 16, 14, Color3.fromRGB(70, 66, 66))
	-- Lava flows down the slope: short glowing slabs on the tier tops.
	for flow = 1, 5 do
		local angle = math.rad(flow * 72 + 20)
		for k = 20, 38 do
			local r = v.baseR - k * v.tier - 2
			local at = Vector3.new(
				v.x + r * math.cos(angle),
				k * v.tier + v.tier / 2,
				v.z + r * math.sin(angle)
			)
			local slab = Kit.decor(
				props,
				"LavaFlow",
				Vector3.new(6, v.tier + 0.2, 3),
				CFrame.new(at) * CFrame.Angles(0, -angle, 0),
				LAVA,
				Enum.Material.Neon
			)
			slab.Name = "LavaFlow"
		end
	end
	-- Steam vents on the tier tops.
	for vent = 1, 6 do
		local k = 6 + vent * 5
		local angle = math.rad(vent * 61 + 7)
		local r = v.baseR - k * v.tier - 6
		local base =
			Vector3.new(v.x + r * math.cos(angle), k * v.tier + v.tier, v.z + r * math.sin(angle))
		local pipe = Props.cylinder(
			props,
			"Vent",
			3,
			3,
			base,
			Color3.fromRGB(70, 64, 62),
			{ collide = false, query = false, shadow = false }
		)
		Kit.smoke(pipe, 8, 4, Color3.fromRGB(235, 235, 240))
	end
	-- Summit sign on the crater rim, facing south.
	Kit.decor(
		props,
		"SummitPost",
		Vector3.new(0.8, 5, 0.8),
		Vector3.new(v.x, top + 2.5, v.z - 96),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		props,
		"SummitSign",
		"OLD SMOKEY\nSUMMIT",
		Vector3.new(14, 5, 0.3),
		Vector3.new(v.x, top + 7.5, v.z - 96),
		Vector3.new(0, 0, -1),
		DARK,
		Color3.fromRGB(255, 150, 60)
	)
end

-- A solid guard rail along the outer edge of the spiral so a runaway truck stays on the mountain.
local function buildRail(props: Folder)
	local v = Roads.VOLCANO
	local center = Vector3.new(v.x, 0, v.z)
	local road
	for _, r in Roads.list do
		if r.id == "SmokeyRoad" then
			road = r
		end
	end
	if not road then
		return
	end
	local offset = road.width / 2 + 0.8
	for i = 3, #road.points - 1 do
		local a, b = road.points[i], road.points[i + 1]
		local mid = (a + b) / 2
		local radial = Vector3.new(mid.X - center.X, 0, mid.Z - center.Z).Unit
		local at = mid + radial * offset + Vector3.new(0, 1.4, 0)
		local dir = b - a
		local cf = CFrame.lookAt(at, at + dir)
		Kit.solid(
			props,
			"SpiralRail",
			Vector3.new(0.8, 2.8, dir.Magnitude + 8),
			cf,
			DARK,
			Enum.Material.Metal
		)
	end
end

local function buildSmelter(map: Instance)
	local site = Vector3.new(2000, 0, 205)
	if not Kit.free("smelter", site, 40) then
		return
	end
	local works = Kit.building(map, "Building_Smelter", "OldSmokeySmelter", "Smelter")
	Kit.solid(
		works,
		"Shed",
		Vector3.new(70, 16, 30),
		site + Vector3.new(0, 8, 0),
		Color3.fromRGB(110, 106, 104),
		Enum.Material.CorrodedMetal
	)
	Kit.solid(
		works,
		"ShedRoof",
		Vector3.new(72, 1, 32),
		site + Vector3.new(0, 16.5, 0),
		DARK,
		Enum.Material.Metal
	)
	for i = -1, 1 do
		local stack = Props.cylinder(
			works,
			"Stack",
			44,
			6,
			site + Vector3.new(i * 20, 17, 18),
			Color3.fromRGB(150, 72, 54),
			{ collide = true, query = true, material = Enum.Material.Brick }
		)
		Kit.smoke(stack, 12, 7, Color3.fromRGB(80, 76, 76))
	end
	for i = -2, 2, 2 do
		Props.cylinder(
			works,
			"SlagPot",
			5,
			8,
			site + Vector3.new(i * 14, 0, -24),
			Color3.fromRGB(255, 112, 30),
			{ collide = true, query = true, material = Enum.Material.Neon }
		)
	end
	Props.sign(
		works,
		"SmelterSign",
		"OLD SMOKEY SMELTER",
		Vector3.new(30, 4, 0.3),
		site + Vector3.new(0, 12, -15.3),
		Vector3.new(0, 0, -1),
		DARK,
		Color3.fromRGB(255, 150, 60)
	)
	Props.lamp(works, site + Vector3.new(-38, 6, -20))
	Props.lamp(works, site + Vector3.new(38, 6, -20))
end

function OldSmokey.build(map: Instance)
	local props = Kit.folder(map, "OldSmokey")
	buildCone(props)
	buildRail(props)
	buildSmelter(map)
end

return OldSmokey
