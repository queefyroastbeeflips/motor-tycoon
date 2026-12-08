--!strict
-- ParkDetail (map lane art pass): the Salvage Speedway and the Stunt Park get the trimmings that make them read as
-- venues. Speedway: a red and white tire wall round the outside of the oval (broken where the stand and the road
-- are), a checkered start/finish arch, infield flags, three billboards. Stunt Park: bunting along the north
-- edge, cones and flag poles beside each launch lane. Decor only (no collision, no query, no shadow).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local ParkDetail = {}

local DARK = Color3.fromRGB(30, 30, 34)
local WHITE = Color3.fromRGB(236, 234, 226)
local RED = Color3.fromRGB(190, 55, 50)
local STEEL = Color3.fromRGB(110, 116, 124)
local FLAGS = {
	Color3.fromRGB(220, 60, 50),
	Color3.fromRGB(240, 200, 60),
	Color3.fromRGB(60, 120, 200),
	Color3.fromRGB(70, 170, 90),
	Color3.fromRGB(235, 235, 230),
}

local function tire(parent: Instance, base: Vector3, color: Color3)
	Props.cylinder(parent, "WallTire", 1.2, 3.2, base, color, {
		collide = false,
		query = false,
		shadow = false,
		material = Enum.Material.Rubber,
	})
end

local function speedway(parent: Instance)
	local cx, cz = 560, -310
	local rx, rz = Roads.SPEEDWAY_RX + 15, Roads.SPEEDWAY_RZ + 15
	for step = 0, 71 do
		local a = math.rad(step * 5)
		local x, z = cx + rx * math.cos(a), cz + rz * math.sin(a)
		-- The stand fills the south side; keep the wall off it.
		local standSide = math.sin(a) < -0.1 and math.abs(x - cx) < 62
		local base = Vector3.new(x, 0, z)
		if not standSide and not Roads.inCorridor(base, 2) then
			local color = if step % 2 == 0 then RED else WHITE
			tire(parent, base, color)
			tire(parent, base + Vector3.new(0, 1.2, 0), if step % 2 == 0 then WHITE else RED)
		end
	end

	-- Checkered start/finish arch over the top of the oval (the track runs east-west there).
	local archZ = cz + Roads.SPEEDWAY_RZ
	for _, dz in { -13, 13 } do
		Kit.decor(
			parent,
			"ArchPost",
			Vector3.new(1.2, 16, 1.2),
			Vector3.new(cx, 8, archZ + dz),
			STEEL,
			Enum.Material.Metal
		)
	end
	for i = 0, 11 do
		for row = 0, 1 do
			local color = if (i + row) % 2 == 0 then WHITE else DARK
			Kit.decor(
				parent,
				"ArchCheck",
				Vector3.new(1.2, 1.3, 2.2),
				Vector3.new(cx, 14.6 + row * 1.3, archZ - 12.1 + i * 2.2),
				color,
				Enum.Material.SmoothPlastic
			)
		end
	end

	-- Infield flags on poles.
	for i = 0, 7 do
		local a = math.rad(i * 45 + 20)
		local x, z =
			cx + (Roads.SPEEDWAY_RX - 26) * math.cos(a), cz + (Roads.SPEEDWAY_RZ - 22) * math.sin(a)
		local base = Vector3.new(x, 0, z)
		if Vector3.new(x - cx, 0, z - cz).Magnitude > 12 then
			Kit.decor(
				parent,
				"FlagPole",
				Vector3.new(0.3, 14, 0.3),
				base + Vector3.new(0, 7, 0),
				STEEL,
				Enum.Material.Metal
			)
			Kit.decor(
				parent,
				"Flag",
				Vector3.new(4, 2.4, 0.1),
				base + Vector3.new(2, 12.6, 0),
				FLAGS[(i % #FLAGS) + 1],
				Enum.Material.Fabric
			)
		end
	end

	-- Billboards outside the north and east sides.
	local boards = {
		{
			base = Vector3.new(cx - 60, 0, cz + rz + 22),
			face = Vector3.new(0, 0, -1),
			text = "SALVAGE\nSPEEDWAY",
		},
		{
			base = Vector3.new(cx + 60, 0, cz + rz + 22),
			face = Vector3.new(0, 0, -1),
			text = "FLASH'S\nGARAGE",
		},
		{
			base = Vector3.new(cx + rx + 24, 0, cz),
			face = Vector3.new(-1, 0, 0),
			text = "TOW\nTONIGHT",
		},
	}
	for _, b in boards do
		local base, face, text = b.base, b.face, b.text
		if Kit.free("speedway billboard", base, 6) then
			for _, off in { -7, 7 } do
				local side = Vector3.new(face.Z, 0, -face.X)
				Kit.decor(
					parent,
					"BoardPost",
					Vector3.new(0.7, 12, 0.7),
					base + side * off + Vector3.new(0, 6, 0),
					STEEL,
					Enum.Material.Metal
				)
			end
			Props.sign(
				parent,
				"Billboard",
				text,
				Vector3.new(18, 7, 0.5),
				base + Vector3.new(0, 13, 0),
				face,
				DARK,
				Color3.fromRGB(255, 210, 80)
			)
		end
	end
end

local function stunt(parent: Instance)
	local cx = 860
	-- Bunting along the north edge: poles every 30 studs and a string of small flags between them.
	local z = -246
	local lastTop: Vector3? = nil
	for i = 0, 6 do
		local x = cx - 90 + i * 30
		local base = Vector3.new(x, 0, z)
		if Kit.free("stunt bunting pole", base, 5) then
			Kit.decor(
				parent,
				"BuntingPole",
				Vector3.new(0.5, 12, 0.5),
				base + Vector3.new(0, 6, 0),
				STEEL,
				Enum.Material.Metal
			)
			local top = base + Vector3.new(0, 11.6, 0)
			if lastTop then
				for f = 1, 9 do
					local t = f / 10
					local sag = math.sin(t * math.pi) * 1.6
					local p = lastTop:Lerp(top, t) - Vector3.new(0, sag, 0)
					Kit.decor(
						parent,
						"Bunting",
						Vector3.new(1.4, 1.4, 0.1),
						CFrame.new(p - Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(45)),
						FLAGS[(f + i) % #FLAGS + 1],
						Enum.Material.Fabric
					)
				end
			end
			lastTop = top
		else
			lastTop = nil
		end
	end
	-- Cones either side of each launch lane start, and a flag pole at each lane.
	for _, lx in { cx - 60, cx, cx + 60 } do
		for _, side in { -11, 11 } do
			for k = 0, 2 do
				local base = Vector3.new(lx + side, 0, -262 - k * 4)
				if Kit.free("stunt cone", base, 2) then
					Kit.decor(
						parent,
						"Cone",
						Vector3.new(1.2, 1.8, 1.2),
						base + Vector3.new(0, 0.9, 0),
						Color3.fromRGB(235, 110, 30),
						Enum.Material.Plastic
					)
					Kit.decor(
						parent,
						"ConeStripe",
						Vector3.new(1.25, 0.4, 1.25),
						base + Vector3.new(0, 1, 0),
						WHITE,
						Enum.Material.Plastic
					)
				end
			end
		end
		local pole = Vector3.new(lx + 14, 0, -258)
		if Kit.free("stunt flag", pole, 3) then
			Kit.decor(
				parent,
				"FlagPole",
				Vector3.new(0.3, 10, 0.3),
				pole + Vector3.new(0, 5, 0),
				STEEL,
				Enum.Material.Metal
			)
			Kit.decor(
				parent,
				"Flag",
				Vector3.new(3.6, 2, 0.1),
				pole + Vector3.new(1.8, 9, 0),
				RED,
				Enum.Material.Fabric
			)
		end
	end
end

function ParkDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "ParkDetail"
	speedway(folder)
	stunt(folder)
	folder.Parent = props
end

return ParkDetail
