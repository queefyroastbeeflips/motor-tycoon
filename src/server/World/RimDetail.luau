--!strict
-- RimDetail (map lane art pass): the Crusher Pit and the Slag Gorge get safety fencing round their edges, so the
-- drops read as drops. Pit: posts, two rails and hazard tape on a rect 6 studs out from the hole, a DANGER sign
-- every 70 studs. Gorge: the same along both rims with signs and red reflectors. Fences break wherever a road
-- crosses (the toll bridge, the quarry road). Decor only (no collision, no query, no shadow).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)

local RimDetail = {}

local POST = Color3.fromRGB(230, 190, 50)
local RAIL = Color3.fromRGB(200, 200, 196)
local TAPE = Color3.fromRGB(230, 120, 40)
local DARK = Color3.fromRGB(30, 30, 34)
local SPACING = 8

-- One straight run of fence from a to b (both on y 0), with signs every signEvery studs.
local function run(
	parent: Instance,
	a: Vector3,
	b: Vector3,
	outward: Vector3,
	signEvery: number,
	label: string
)
	local d = b - a
	local length = d.Magnitude
	local along = d / length
	local count = math.floor(length / SPACING)
	local last: Vector3? = nil
	for i = 0, count do
		local base = a + along * (i * SPACING)
		if Roads.inCorridor(base, 5) then
			last = nil
		else
			Kit.decor(
				parent,
				"RimPost",
				Vector3.new(0.5, 3.4, 0.5),
				base + Vector3.new(0, 1.7, 0),
				POST,
				Enum.Material.Metal
			)
			if last then
				local mid = (last + base) / 2
				for _, y in { 1.2, 2.8 } do
					Kit.decor(
						parent,
						"RimRail",
						Vector3.new(0.2, 0.3, SPACING),
						CFrame.lookAt(mid + Vector3.new(0, y, 0), base + Vector3.new(0, y, 0)),
						if y > 2 then TAPE else RAIL,
						Enum.Material.Metal
					)
				end
			end
			last = base
			if (i * SPACING) % signEvery < SPACING and i > 0 then
				Kit.decor(
					parent,
					"SignPost",
					Vector3.new(0.4, 5, 0.4),
					base + outward * 0.8 + Vector3.new(0, 2.5, 0),
					DARK,
					Enum.Material.Metal
				)
				Props.sign(
					parent,
					"RimSign",
					label,
					Vector3.new(4.4, 2.4, 0.2),
					base + outward * 0.8 + Vector3.new(0, 5.4, 0),
					outward,
					POST,
					DARK
				)
			end
		end
	end
end

function RimDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "RimDetail"
	for _, hole in Regions.HOLES do
		local g = 6
		local x0, x1, z0, z1 = hole.minX - g, hole.maxX + g, hole.minZ - g, hole.maxZ + g
		if hole.id == "CrusherPit" then
			run(
				folder,
				Vector3.new(x0, 0, z0),
				Vector3.new(x1, 0, z0),
				Vector3.new(0, 0, -1),
				70,
				"DANGER\nPIT EDGE"
			)
			run(
				folder,
				Vector3.new(x1, 0, z0),
				Vector3.new(x1, 0, z1),
				Vector3.new(1, 0, 0),
				70,
				"DANGER\nPIT EDGE"
			)
			run(
				folder,
				Vector3.new(x1, 0, z1),
				Vector3.new(x0, 0, z1),
				Vector3.new(0, 0, 1),
				70,
				"DANGER\nPIT EDGE"
			)
			run(
				folder,
				Vector3.new(x0, 0, z1),
				Vector3.new(x0, 0, z0),
				Vector3.new(-1, 0, 0),
				70,
				"DANGER\nPIT EDGE"
			)
		else
			-- The gorge is a long thin cut: fence the two long rims only.
			run(
				folder,
				Vector3.new(x0, 0, z0),
				Vector3.new(x0, 0, z1),
				Vector3.new(-1, 0, 0),
				90,
				"DANGER\nSLAG"
			)
			run(
				folder,
				Vector3.new(x1, 0, z0),
				Vector3.new(x1, 0, z1),
				Vector3.new(1, 0, 0),
				90,
				"DANGER\nSLAG"
			)
		end
	end
	folder.Parent = props
end

return RimDetail
