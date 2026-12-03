--!strict
-- SlagGorge (map lane, Session E): a 60 wide, 80 deep cut running north to south at x = 1500 (Regions.HOLES
-- "SlagGorge"), glowing slag along the bottom with steam vents, crossed by the Rusty Mile Toll Bridge at z = 400.
-- The bridge deck is the TollBridge road itself; this module adds the rails, the steel truss, the gantry sign and a
-- toll plaza. The boom gate (tag TollGate) is open and decor for now: the build lane can hook a toll onto it.
-- Docs: MAP_FUN_PLAN.md ("Slag Gorge", "Rusty Mile Toll Bridge").

local CollectionService = game:GetService("CollectionService")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)

local SlagGorge = {}

local CX = 1500
local Z0, Z1 = -300, 1100
local DEPTH = 80
local LENGTH = Z1 - Z0
local MID_Z = (Z0 + Z1) / 2
local BRIDGE_Z = 400

local ROCK = Color3.fromRGB(96, 78, 70)
local STRATA =
	{ Color3.fromRGB(122, 96, 80), Color3.fromRGB(78, 64, 60), Color3.fromRGB(140, 104, 78) }
local RUST = Color3.fromRGB(150, 78, 52)
local DARK = Color3.fromRGB(44, 46, 52)
local WHITE = Color3.fromRGB(236, 234, 226)
local RED = Color3.fromRGB(176, 52, 44)

local function buildCut(props: Folder)
	Kit.solid(
		props,
		"GorgeFloor",
		Vector3.new(60, 8, LENGTH),
		Vector3.new(CX, -DEPTH - 4, MID_Z),
		Color3.fromRGB(70, 60, 56),
		Enum.Material.Basalt
	)
	local h = DEPTH + 8
	for _, side in { -1, 1 } do
		Kit.mass(
			props,
			"GorgeWall",
			Vector3.new(4, h, LENGTH + 8),
			Vector3.new(CX + side * 32, -h / 2, MID_Z),
			ROCK,
			Enum.Material.Slate
		)
		for band = 0, 4 do
			Kit.decor(
				props,
				"GorgeStrata",
				Vector3.new(0.8, 5, LENGTH),
				Vector3.new(CX + side * 29.6, -8 - band * 14, MID_Z),
				STRATA[band % 3 + 1],
				Enum.Material.Slate
			)
		end
	end
	-- The slag river: a bright strip down the floor, with steam vents along it.
	Kit.decor(
		props,
		"SlagRiver",
		Vector3.new(22, 0.4, LENGTH - 20),
		Vector3.new(CX, -DEPTH + 0.2, MID_Z),
		Color3.fromRGB(255, 112, 30),
		Enum.Material.Neon
	)
	for i = 0, 5 do
		local vent = Props.cylinder(
			props,
			"SteamVent",
			4,
			5,
			Vector3.new(CX + (if i % 2 == 0 then -16 else 16), -DEPTH, Z0 + 120 + i * 230),
			Color3.fromRGB(60, 56, 54),
			{ collide = false, query = false, shadow = false, material = Enum.Material.Basalt }
		)
		Kit.smoke(vent, 10, 6, Color3.fromRGB(230, 230, 235))
	end
end

local function buildBridge(props: Folder)
	local x0, x1 = 1440, 1560
	for _, side in { -1, 1 } do
		local z = BRIDGE_Z + side * 10.6
		-- Solid rails along the deck so a truck stays on it.
		Kit.mass(
			props,
			"BridgeRail",
			Vector3.new(x1 - x0, 1.6, 0.6),
			Vector3.new(CX, 1, z),
			RUST,
			Enum.Material.Metal
		)
		-- Truss: posts every 20 studs, a top chord, diagonal braces.
		for x = x0, x1, 20 do
			Kit.decor(
				props,
				"TrussPost",
				Vector3.new(0.8, 14, 0.8),
				Vector3.new(x, 7, z),
				RUST,
				Enum.Material.Metal
			)
		end
		Kit.decor(
			props,
			"TrussChord",
			Vector3.new(x1 - x0, 1, 1),
			Vector3.new(CX, 14.5, z),
			RUST,
			Enum.Material.Metal
		)
		for x = x0, x1 - 20, 20 do
			local a = Vector3.new(x, 0.5, z)
			local b = Vector3.new(x + 20, 14, z)
			Kit.decor(
				props,
				"TrussBrace",
				Vector3.new(0.5, 0.5, (b - a).Magnitude),
				CFrame.lookAt((a + b) / 2, b),
				RUST,
				Enum.Material.Metal
			)
		end
	end
	for x = x0 + 10, x1 - 10, 20 do
		Kit.decor(
			props,
			"TrussCross",
			Vector3.new(0.8, 0.8, 22),
			Vector3.new(x, 14.5, BRIDGE_Z),
			RUST,
			Enum.Material.Metal
		)
	end
	-- Under-deck girders and two piers standing on the gorge floor.
	Kit.decor(
		props,
		"DeckGirder",
		Vector3.new(x1 - x0, 3, 3),
		Vector3.new(CX, -2, BRIDGE_Z - 6),
		DARK,
		Enum.Material.Metal
	)
	Kit.decor(
		props,
		"DeckGirder",
		Vector3.new(x1 - x0, 3, 3),
		Vector3.new(CX, -2, BRIDGE_Z + 6),
		DARK,
		Enum.Material.Metal
	)
	for _, dx in { -20, 20 } do
		Props.cylinder(
			props,
			"BridgePier",
			DEPTH - 3,
			6,
			Vector3.new(CX + dx, -DEPTH, BRIDGE_Z),
			Color3.fromRGB(110, 106, 100),
			{ collide = false, query = false, shadow = false, material = Enum.Material.Concrete }
		)
	end
end

local function buildPlaza(map: Instance, props: Folder)
	-- Gantry over the approach with the bridge sign, facing the drivers coming from the west.
	for _, dz in { -14, 14 } do
		Kit.mass(
			props,
			"GantryPost",
			Vector3.new(1.2, 16, 1.2),
			Vector3.new(1420, 8, BRIDGE_Z + dz),
			DARK,
			Enum.Material.Metal
		)
	end
	Kit.decor(
		props,
		"GantryBeam",
		Vector3.new(1.4, 1.6, 30),
		Vector3.new(1420, 16, BRIDGE_Z),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		props,
		"BridgeSign",
		"RUSTY MILE BRIDGE",
		Vector3.new(24, 3.2, 0.3),
		Vector3.new(1419, 13.6, BRIDGE_Z),
		Vector3.new(-1, 0, 0),
		RED,
		WHITE
	)
	Props.sign(
		props,
		"BridgeSignEast",
		"OLD SMOKEY AHEAD",
		Vector3.new(22, 3, 0.3),
		Vector3.new(1581, 8, BRIDGE_Z - 16),
		Vector3.new(-1, 0, 0),
		DARK,
		Color3.fromRGB(255, 150, 60)
	)

	-- Toll booth beside the road, with a boom gate across the lanes (decor, open).
	local booth = Kit.building(map, "Building_TollBooth", "TollBooth", "TollBooth")
	Kit.solid(
		booth,
		"Booth",
		Vector3.new(6, 9, 8),
		Vector3.new(1436, 4.5, BRIDGE_Z + 26),
		Color3.fromRGB(196, 150, 70),
		Enum.Material.Metal
	)
	Kit.solid(
		booth,
		"BoothRoof",
		Vector3.new(8, 0.8, 10),
		Vector3.new(1436, 9.4, BRIDGE_Z + 26),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		booth,
		"BoothSign",
		"TOLL",
		Vector3.new(5, 2, 0.3),
		Vector3.new(1432.9, 7, BRIDGE_Z + 26),
		Vector3.new(-1, 0, 0),
		WHITE,
		DARK
	)
	local gate = Instance.new("Model")
	gate.Name = "TollGate"
	gate.Parent = props
	CollectionService:AddTag(gate, "TollGate")
	for stripe = 0, 4 do
		Kit.decor(
			gate,
			"BoomStripe",
			Vector3.new(0.6, 0.6, 4),
			Vector3.new(1428, 11 + stripe * 0.01, BRIDGE_Z - 11 + stripe * 8 + 2),
			if stripe % 2 == 0 then RED else WHITE,
			nil
		)
	end
	Kit.decor(
		gate,
		"BoomPost",
		Vector3.new(0.9, 7, 0.9),
		Vector3.new(1428, 3.5, BRIDGE_Z + 16),
		DARK,
		Enum.Material.Metal
	)
	Props.lamp(props, Vector3.new(1430, 9, BRIDGE_Z + 20))
end

function SlagGorge.build(map: Instance)
	local props = Kit.folder(map, "SlagGorge")
	buildCut(props)
	buildBridge(props)
	buildPlaza(map, props)
end

return SlagGorge
