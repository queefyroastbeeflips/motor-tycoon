--!strict
-- TeardownSpot (map lane, SEASON1_SPECS S7 "the Ironworks Teardown"): the dead factory press in the open Ironworks
-- scrapyard. One huge rusting forging press stands on a hazard-edged pad between the two scrap heaps. It is plain
-- props: the build lane's Legend Contract decides when it counts as "open" (the model carries the attributes below,
-- so nothing about the contract lives in the map).
--   Model "TeardownPress" (under Map.Props), tag "TeardownSpot", attributes ContractId "IronworksTeardown",
--   StripSteps 60, PadSize (the pad box the crew works inside).
--   Six small tagged markers "TeardownStandSpot" (attribute Index 1..6) ring the press: where the strip steps happen.
-- Everything is non-colliding except the press body itself, so a truck can drive up to the pad.

local CollectionService = game:GetService("CollectionService")

local Props = require(script.Parent.Props)

local TeardownSpot = {}

-- Centre of the pad: the gap between the two scrap heaps (x 948..970) in the open yard (x 896..996, z 1090..1170).
TeardownSpot.CENTRE = Vector3.new(959, 0, 1130)
TeardownSpot.PAD_SIZE = Vector3.new(20, 0.3, 26)
TeardownSpot.STRIP_STEPS = 60

local RUST = Color3.fromRGB(150, 82, 52)
local DARK_RUST = Color3.fromRGB(112, 66, 48)
local STEEL = Color3.fromRGB(70, 74, 82)
local CONCRETE = Color3.fromRGB(128, 130, 128)
local HAZARD = Color3.fromRGB(240, 190, 40)
local DARK = Color3.fromRGB(46, 50, 56)

local SOLID: Props.PartOptions = { collide = true, query = true, material = Enum.Material.Metal }
local FLAT: Props.PartOptions = { collide = false, query = false, shadow = false }

-- Centre of stand spot `index` (1..6): three on each long side, outside the columns.
function TeardownSpot.standSpot(index: number): Vector3
	local c = TeardownSpot.CENTRE
	local side = if index <= 3 then -1 else 1
	local row = ((index - 1) % 3) - 1
	return Vector3.new(c.X + side * 8.5, 0.35, c.Z + row * 7)
end

function TeardownSpot.build(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local c = TeardownSpot.CENTRE
	local model = Instance.new("Model")
	model.Name = "TeardownPress"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Region", "Ironworks")
	model:SetAttribute("ContractId", "IronworksTeardown")
	model:SetAttribute("StripSteps", TeardownSpot.STRIP_STEPS)
	model:SetAttribute("PadSize", Vector3.new(TeardownSpot.PAD_SIZE.X, 0, TeardownSpot.PAD_SIZE.Z))
	model.Parent = props
	CollectionService:AddTag(model, "TeardownSpot")

	-- Pad with a hazard edge on the long sides.
	local pad = Props.part(
		model,
		"Pad",
		TeardownSpot.PAD_SIZE,
		CFrame.new(c.X, 0.15, c.Z),
		CONCRETE,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Concrete }
	)
	pad:SetAttribute("TeardownPad", true)
	for _, side in { -1, 1 } do
		Props.part(
			model,
			"PadEdge",
			Vector3.new(0.6, 0.06, TeardownSpot.PAD_SIZE.Z),
			CFrame.new(c.X + side * (TeardownSpot.PAD_SIZE.X / 2 - 0.5), 0.33, c.Z),
			HAZARD,
			FLAT
		)
	end

	-- Press body: bed, four columns, crown, hanging platen and the hydraulic ram on top.
	Props.part(model, "Bed", Vector3.new(14, 3, 22), CFrame.new(c.X, 1.5, c.Z), STEEL, SOLID)
	for _, sx in { -5.5, 5.5 } do
		for _, sz in { -9, 9 } do
			Props.part(
				model,
				"Column",
				Vector3.new(2, 14, 2),
				CFrame.new(c.X + sx, 10, c.Z + sz),
				RUST,
				SOLID
			)
		end
	end
	Props.part(model, "Crown", Vector3.new(14, 4, 22), CFrame.new(c.X, 19, c.Z), DARK_RUST, SOLID)
	Props.part(model, "Platen", Vector3.new(9, 3, 13), CFrame.new(c.X, 12, c.Z), STEEL, SOLID)
	Props.cylinder(model, "Ram", 3.5, 3, Vector3.new(c.X, 13.5, c.Z), RUST, SOLID)
	-- Die block on the bed under the platen, a control cabinet and two pipe runs.
	Props.part(model, "Die", Vector3.new(7, 2, 10), CFrame.new(c.X, 4, c.Z), DARK, SOLID)
	Props.part(
		model,
		"Cabinet",
		Vector3.new(3, 5, 2.4),
		CFrame.new(c.X + 9.5, 2.5, c.Z - 11),
		Color3.fromRGB(120, 124, 128),
		SOLID
	)
	for _, side in { -1, 1 } do
		Props.cylinder(
			model,
			"Pipe",
			9,
			1,
			Vector3.new(c.X + side * 6.2, 14, c.Z + 11.5),
			DARK_RUST,
			{ collide = false, query = false, shadow = false, material = Enum.Material.Metal }
		)
	end

	-- Warning sign on the west face of the crown, readable from the yard gate.
	Props.sign(
		model,
		"Sign",
		"PRESS 7 - DEAD\nSTRIP CREW ONLY",
		Vector3.new(14, 3, 0.4),
		Vector3.new(c.X - 7.2, 19, c.Z),
		Vector3.new(-1, 0, 0),
		DARK,
		HAZARD
	)

	-- The six places a crew stands to work: small flat markers, tagged for the build lane.
	for index = 1, 6 do
		local spot = Props.part(
			model,
			"TeardownStandSpot",
			Vector3.new(2.6, 0.06, 2.6),
			CFrame.new(TeardownSpot.standSpot(index)),
			HAZARD,
			FLAT
		)
		spot:SetAttribute("Index", index)
		CollectionService:AddTag(spot, "TeardownStandSpot")
	end
end

return TeardownSpot
