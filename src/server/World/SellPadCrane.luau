--!strict
-- SellPadCrane (map lane, LANE_WORKLIST "Update 1 / Map", UPDATE1_SPECS U3): the magnet crane prop beside the Parts
-- Sell Pad at (27, 29). A mast on the east side, a boom reaching over the pad centre, a cable and a magnet disc.
-- The build lane animates the arm for the sell show: the boom, cable and magnet are separate named parts so they
-- can swing and lift ("CraneBoom", "CraneCable", "CraneMagnet"; the mast and base are fixed). The lift path over the
-- pad stays clear: the magnet hangs at y 10.2 and nothing else stands over the pad. MapAudit checks that.

local Props = require(script.Parent.Props)

local SellPadCrane = {}

SellPadCrane.PAD = Vector3.new(27, 0, 29) -- PartWorldService.PAD_CENTER (pad is 14 x 14)
SellPadCrane.MAST = Vector3.new(39, 0, 29)
SellPadCrane.MAGNET_Y = 10.8

local STEEL = Color3.fromRGB(70, 74, 82)
local YELLOW = Color3.fromRGB(240, 190, 40)
local DARK = Color3.fromRGB(34, 38, 46)

function SellPadCrane.build(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local model = Instance.new("Model")
	model.Name = "SellPadCrane"
	model.Parent = props
	local mast = SellPadCrane.MAST
	local pad = SellPadCrane.PAD

	Props.part(
		model,
		"CraneBase",
		Vector3.new(5, 1, 5),
		CFrame.new(mast.X, 0.5, mast.Z),
		DARK,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	Props.part(
		model,
		"CraneMast",
		Vector3.new(1.6, 18, 1.6),
		CFrame.new(mast.X, 10, mast.Z),
		YELLOW,
		{ collide = true, query = true, material = Enum.Material.Metal }
	)
	Props.part(
		model,
		"CraneCab",
		Vector3.new(3, 2.6, 3.4),
		CFrame.new(mast.X + 1.2, 15, mast.Z),
		STEEL,
		{ collide = false, query = false, material = Enum.Material.Metal }
	)
	Props.part(
		model,
		"CraneWindow",
		Vector3.new(0.2, 1.4, 2.4),
		CFrame.new(mast.X - 0.35, 15.2, mast.Z),
		Color3.fromRGB(120, 190, 230),
		{ collide = false, query = false, material = Enum.Material.Glass, transparency = 0.3 }
	)

	-- Boom from the mast to past the pad centre, a counterweight on the short end, a warning light at the top.
	local boomLength = mast.X - pad.X + 3
	Props.part(
		model,
		"CraneBoom",
		Vector3.new(boomLength, 1.2, 1.2),
		CFrame.new(mast.X - boomLength / 2 + 1.5, 19, mast.Z),
		YELLOW,
		{ collide = false, query = false, material = Enum.Material.Metal }
	)
	Props.part(
		model,
		"CraneCounterweight",
		Vector3.new(3, 2, 2.4),
		CFrame.new(mast.X + 2.6, 19, mast.Z),
		STEEL,
		{ collide = false, query = false, material = Enum.Material.Concrete }
	)
	Props.part(
		model,
		"CraneBeacon",
		Vector3.new(0.9, 0.9, 0.9),
		CFrame.new(mast.X, 19.9, mast.Z),
		Color3.fromRGB(255, 80, 60),
		{ collide = false, query = false, material = Enum.Material.Neon }
	)

	-- Cable and magnet hang over the pad centre. Not queryable, so the lift path reads as clear ground.
	local cableTop = 18.4
	local cableLength = cableTop - (SellPadCrane.MAGNET_Y + 0.6)
	Props.part(
		model,
		"CraneCable",
		Vector3.new(0.25, cableLength, 0.25),
		CFrame.new(pad.X, cableTop - cableLength / 2, pad.Z),
		STEEL,
		{ collide = false, query = false }
	)
	local magnet = Props.cylinder(
		model,
		"CraneMagnet",
		1.2,
		4,
		Vector3.new(pad.X, SellPadCrane.MAGNET_Y - 0.6, pad.Z),
		DARK
	)
	magnet.CanCollide = false
	magnet.CanQuery = false
	Props.part(
		model,
		"CraneMagnetRim",
		Vector3.new(0.4, 0.4, 0.4),
		CFrame.new(pad.X, SellPadCrane.MAGNET_Y + 0.7, pad.Z),
		YELLOW,
		{ collide = false, query = false, material = Enum.Material.Metal }
	)
end

return SellPadCrane
