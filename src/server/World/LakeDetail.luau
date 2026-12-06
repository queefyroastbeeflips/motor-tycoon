--!strict
-- LakeDetail (map lane art pass): the shoreline of Lake Rust. Reed clumps and rocks on the east and south banks,
-- driftwood, floating rust-colored lily pads and pale ripple rings on the water, and a net-drying rack and a
-- beached rowboat by Reed's shack. Decor only under Map.Props (no collision, no query, no shadow), about 130 parts.
-- The west bank is left alone: LakeRoad and the pier come in from there.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local LakeDetail = {}

local REED = Color3.fromRGB(122, 124, 68)
local REED_DARK = Color3.fromRGB(88, 96, 56)
local ROCK = Color3.fromRGB(110, 104, 94)
local DRIFT = Color3.fromRGB(150, 128, 98)
local PAD = Color3.fromRGB(140, 92, 56)
local RIPPLE = Color3.fromRGB(200, 186, 150)

function LakeDetail.build(props: Instance, center: Vector3, radius: number)
	local folder = Instance.new("Folder")
	folder.Name = "LakeDetail"
	local rng = Random.new(8821)

	-- Reed clumps along the east and south bank (angles -100 to 80 degrees, 0 = east).
	for i = 0, 17 do
		local a = math.rad(-100 + i * 10 + rng:NextNumber(-3, 3))
		local r = radius + 2 + rng:NextNumber(0, 5)
		local x, z = center.X + math.cos(a) * r, center.Z + math.sin(a) * r
		for k = 1, 3 do
			local h = rng:NextNumber(3, 5.5)
			local part = Kit.decor(
				folder,
				"Reed",
				Vector3.new(0.35, h, 0.35),
				CFrame.new(x + (k - 2) * 0.7, h / 2, z + rng:NextNumber(-0.6, 0.6))
					* CFrame.Angles(
						math.rad(rng:NextNumber(-8, 8)),
						0,
						math.rad(rng:NextNumber(-8, 8))
					),
				if k == 2 then REED_DARK else REED
			)
			part.Name = "Reed"
		end
		if i % 3 == 0 then
			Kit.decor(
				folder,
				"ReedHead",
				Vector3.new(0.6, 1.4, 0.6),
				Vector3.new(x, 5.2, z),
				Color3.fromRGB(96, 66, 44)
			)
		end
	end

	-- Shore rocks, chunky and low, a few half in the water.
	for _ = 1, 12 do
		local a = math.rad(rng:NextNumber(-110, 100))
		local r = radius + rng:NextNumber(-3, 7)
		local s = rng:NextNumber(2, 4.5)
		Kit.decor(
			folder,
			"ShoreRock",
			Vector3.new(s * 1.3, s * 0.8, s),
			CFrame.new(center.X + math.cos(a) * r, s * 0.3, center.Z + math.sin(a) * r)
				* CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(rng:NextNumber(-10, 10))),
			ROCK,
			Enum.Material.Slate
		)
	end

	-- Driftwood logs lying on the bank.
	for i = 1, 5 do
		local a = math.rad(-70 + i * 28)
		local r = radius + 6
		Kit.decor(
			folder,
			"Driftwood",
			Vector3.new(rng:NextNumber(5, 8), 0.8, 0.8),
			CFrame.new(center.X + math.cos(a) * r, 0.5, center.Z + math.sin(a) * r)
				* CFrame.Angles(0, a + math.rad(rng:NextNumber(-40, 40)), 0),
			DRIFT,
			Enum.Material.Wood
		)
	end

	-- Lily pads and ripple rings floating on the water surface (water top is about y 1.3).
	for i = 1, 16 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(18, radius - 10)
		local x, z = center.X + math.cos(a) * r, center.Z + math.sin(a) * r
		-- Keep the pier lane (west, z about 780) and the island middle clear.
		if not (x < center.X - 40 and math.abs(z - center.Z) < 8) then
			local pad = Props.cylinder(
				folder,
				"LilyPad",
				0.1,
				rng:NextNumber(2.4, 4),
				Vector3.new(x, 1.3, z),
				PAD
			)
			pad.CanCollide = false
			pad.CanQuery = false
			pad.CastShadow = false
			if i % 4 == 0 then
				local ring = Props.cylinder(
					folder,
					"Ripple",
					0.05,
					rng:NextNumber(8, 12),
					Vector3.new(x + 4, 1.33, z + 3),
					RIPPLE,
					{ transparency = 0.7 }
				)
				ring.CanCollide = false
				ring.CanQuery = false
				ring.CastShadow = false
			end
		end
	end

	-- Net-drying rack and a beached rowboat beside Reed's shack (shack at -372, 806; door faces +X).
	local rx, rz = -358, 822
	for _, dx in { -3, 3 } do
		Kit.decor(
			folder,
			"RackPost",
			Vector3.new(0.5, 6, 0.5),
			Vector3.new(rx + dx, 3, rz),
			DRIFT,
			Enum.Material.Wood
		)
	end
	Kit.decor(
		folder,
		"RackBar",
		Vector3.new(7, 0.4, 0.4),
		Vector3.new(rx, 5.8, rz),
		DRIFT,
		Enum.Material.Wood
	)
	Kit.decor(
		folder,
		"Net",
		Vector3.new(6, 3.4, 0.1),
		Vector3.new(rx, 4, rz),
		Color3.fromRGB(150, 138, 100),
		Enum.Material.Fabric
	).Transparency =
		0.35
	local hull = Color3.fromRGB(70, 100, 108)
	local bx, bz = -345, 832
	Kit.decor(
		folder,
		"BoatHull",
		Vector3.new(3.6, 1.2, 8),
		Vector3.new(bx, 0.8, bz),
		hull,
		Enum.Material.Wood
	)
	for _, side in { -1, 1 } do
		Kit.decor(
			folder,
			"BoatSide",
			Vector3.new(0.3, 1.2, 8),
			Vector3.new(bx + side * 1.7, 1.6, bz),
			hull:Lerp(Color3.new(0, 0, 0), 0.15),
			Enum.Material.Wood
		)
	end
	Kit.decor(
		folder,
		"BoatSeat",
		Vector3.new(3.2, 0.3, 1),
		Vector3.new(bx, 1.5, bz),
		DRIFT,
		Enum.Material.Wood
	)
	Kit.decor(
		folder,
		"Oar",
		Vector3.new(0.25, 0.25, 6),
		CFrame.new(bx + 3.2, 0.6, bz + 1) * CFrame.Angles(0, math.rad(20), 0),
		DRIFT,
		Enum.Material.Wood
	)

	folder.Parent = props
end

return LakeDetail
