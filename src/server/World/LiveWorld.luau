--!strict
-- LiveWorld (map lane, Session E): things that move, so the map feels alive (docs/MAP_FUN_PLAN.md, "A living world").
-- Salvage Junction: a freight rail line across the empty interior at z = 560 with a station, a crossing where it
-- meets GateCutoff, and a push-pull freight train that shuttles end to end. A wind farm whose rotors turn. Three
-- hot-air balloons that drift and bob over Westfield. All moving parts are NON-COLLIDING decor (a train that hits
-- trucks is a hazard, not a toy); only the station and turbine towers are solid. One shared loop moves everything,
-- 10 times a second, and only the things with a player nearby, so a quiet server pays almost nothing.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Props = require(script.Parent.Props)

local LiveWorld = {}

LiveWorld.RAIL_Z = 560
LiveWorld.RAIL_X0 = -440
LiveWorld.RAIL_X1 = 640
LiveWorld.CROSSING_X = 520 -- where GateCutoff crosses the line (a control point of that road)
LiveWorld.TRAIN_SPEED = 38
LiveWorld.TRAIN_HALF = 47

local DARK = Color3.fromRGB(44, 46, 52)
local GRAVEL = Color3.fromRGB(96, 92, 86)
local TIE = Color3.fromRGB(70, 50, 36)
local STEEL = Color3.fromRGB(150, 154, 160)
local RED = Color3.fromRGB(176, 52, 44)
local WHITE = Color3.fromRGB(236, 234, 226)

type Mover = {
	position: Vector3,
	radius: number,
	update: (t: number) -> (),
}

local movers: { Mover } = {}
local loopStarted = false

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

local function solid(
	model: Model,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		model,
		name,
		size,
		CFrame.new(position),
		color,
		{ collide = true, query = true, material = material }
	)
end

function LiveWorld.addMover(mover: Mover)
	table.insert(movers, mover)
end

local function startLoop()
	if loopStarted then
		return
	end
	loopStarted = true
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		accumulator = 0
		local positions: { Vector3 } = {}
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				table.insert(positions, root.Position)
			end
		end
		if #positions == 0 then
			return
		end
		local t = os.clock()
		for _, mover in movers do
			for _, at in positions do
				if (at - mover.position).Magnitude <= mover.radius then
					mover.update(t)
					break
				end
			end
		end
	end)
end

-- Rail line, ties, gravel bed, crossing and station -------------------------------------------------------------

local function buildRail(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local z = LiveWorld.RAIL_Z
	local x0, x1 = LiveWorld.RAIL_X0, LiveWorld.RAIL_X1
	local length = x1 - x0
	local midX = (x0 + x1) / 2

	local folder = Instance.new("Folder")
	folder.Name = "SalvageJunctionRail"
	folder.Parent = props

	decor(
		folder,
		"RailBed",
		Vector3.new(length, 0.3, 9),
		Vector3.new(midX, 0.15, z),
		GRAVEL,
		Enum.Material.Pebble
	)
	for _, dz in { -2.4, 2.4 } do
		decor(
			folder,
			"Rail",
			Vector3.new(length, 0.5, 0.6),
			Vector3.new(midX, 0.55, z + dz),
			STEEL,
			Enum.Material.Metal
		)
	end
	local step = 8
	for x = x0 + 4, x1 - 4, step do
		decor(
			folder,
			"Tie",
			Vector3.new(1.2, 0.4, 8),
			Vector3.new(x, 0.35, z),
			TIE,
			Enum.Material.Wood
		)
	end
	-- Buffer stops at both ends.
	for _, end_ in { { x0 - 1, 1 }, { x1 + 1, -1 } } do
		decor(
			folder,
			"BufferStop",
			Vector3.new(1.4, 3, 8),
			Vector3.new(end_[1], 1.5, z),
			RED,
			Enum.Material.Metal
		)
	end
end

-- Crossbucks, bells and a flashing pair of red lights on both sides of the road crossing.
local lampParts: { Part } = {}
local function buildCrossing(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local cx, z = LiveWorld.CROSSING_X, LiveWorld.RAIL_Z
	for _, side in { -1, 1 } do
		local px = cx + side * 11
		local pz = z + side * 7
		decor(
			props,
			"CrossingPost",
			Vector3.new(0.6, 9, 0.6),
			Vector3.new(px, 4.5, pz),
			DARK,
			Enum.Material.Metal
		)
		-- Crossbuck: two boards at 45 degrees.
		for _, angle in { 45, -45 } do
			Props.part(
				props,
				"Crossbuck",
				Vector3.new(7, 1.1, 0.3),
				CFrame.new(px, 8.6, pz) * CFrame.Angles(0, 0, math.rad(angle)),
				WHITE,
				{ material = Enum.Material.SmoothPlastic }
			)
		end
		for _, dx in { -1.3, 1.3 } do
			local lamp = decor(
				props,
				"CrossingLamp",
				Vector3.new(1.1, 1.1, 1.1),
				Vector3.new(px + dx, 5.4, pz),
				Color3.fromRGB(90, 24, 20),
				Enum.Material.SmoothPlastic
			)
			lamp.Shape = Enum.PartType.Ball
			table.insert(lampParts, lamp)
		end
	end
	Props.sign(
		props,
		"CrossingSign",
		"RAILROAD\nCROSSING",
		Vector3.new(7, 3, 0.3),
		Vector3.new(cx - 11, 12.6, z - 7),
		Vector3.new(0, 0, -1),
		WHITE,
		DARK
	)
end

local function buildStation(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local props = map:FindFirstChild("Props") :: Instance
	local sx, z = -120, LiveWorld.RAIL_Z - 9.5

	local model = Instance.new("Model")
	model.Name = "Building_SalvageJunction"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", "SalvageJunction")
	CollectionService:AddTag(model, "Station")
	model.Parent = buildings

	solid(
		model,
		"Platform",
		Vector3.new(70, 1.4, 9),
		Vector3.new(sx, 0.7, z),
		Color3.fromRGB(150, 150, 146),
		Enum.Material.Concrete
	)
	solid(
		model,
		"Hut",
		Vector3.new(16, 8, 7),
		Vector3.new(sx - 20, 5.4, z - 10),
		Color3.fromRGB(150, 70, 52),
		Enum.Material.Brick
	)
	solid(
		model,
		"HutRoof",
		Vector3.new(18, 0.8, 9),
		Vector3.new(sx - 20, 9.8, z - 10),
		DARK,
		Enum.Material.Metal
	)
	for _, dx in { 8, 34 } do
		solid(
			model,
			"ShelterPillar",
			Vector3.new(1, 9, 1),
			Vector3.new(sx + dx, 5.9, z - 3),
			DARK,
			Enum.Material.Metal
		)
		solid(
			model,
			"ShelterPillar",
			Vector3.new(1, 9, 1),
			Vector3.new(sx + dx, 5.9, z + 3),
			DARK,
			Enum.Material.Metal
		)
	end
	solid(
		model,
		"ShelterRoof",
		Vector3.new(30, 0.8, 9),
		Vector3.new(sx + 21, 10.8, z),
		DARK,
		Enum.Material.Metal
	)
	Props.sign(
		model,
		"StationSign",
		"SALVAGE JUNCTION",
		Vector3.new(18, 3, 0.3),
		Vector3.new(sx - 20, 11.6, z - 14.1),
		Vector3.new(0, 0, -1),
		RED,
		WHITE
	)
	for _, dx in { 14, 28 } do
		decor(
			props,
			"Bench",
			Vector3.new(6, 0.6, 1.6),
			Vector3.new(sx + dx, 2.3, z - 2.6),
			Color3.fromRGB(110, 78, 52),
			Enum.Material.Wood
		)
	end
	Props.lamp(props, Vector3.new(sx - 5, 1.4, z - 3))
	Props.lamp(props, Vector3.new(sx + 40, 1.4, z - 3))
end

-- The train: locomotive, four wagons, locomotive. Symmetric, so running it back the other way looks right.
local function buildTrain(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local z = LiveWorld.RAIL_Z
	local startX = LiveWorld.RAIL_X0 + LiveWorld.TRAIN_HALF + 8

	local model = Instance.new("Model")
	model.Name = "FreightTrain"
	model.Parent = props
	CollectionService:AddTag(model, "FreightTrain")

	local function part(
		name: string,
		size: Vector3,
		dx: number,
		y: number,
		color: Color3,
		material: Enum.Material?
	)
		return decor(model, name, size, Vector3.new(startX + dx, y, z), color, material)
	end

	local function loco(dx: number)
		part("LocoChassis", Vector3.new(14, 1.2, 6), dx, 1.7, DARK, Enum.Material.Metal)
		part("LocoBody", Vector3.new(14, 4.4, 5.6), dx, 4.5, RED, Enum.Material.Metal)
		part(
			"LocoCab",
			Vector3.new(5, 3, 5.6),
			dx + (if dx < 0 then -4.4 else 4.4),
			8.2,
			RED,
			Enum.Material.Metal
		)
		part("LocoStripe", Vector3.new(14.2, 0.8, 5.8), dx, 4.9, WHITE, nil)
		part(
			"LocoExhaust",
			Vector3.new(1.4, 1.6, 1.4),
			dx + (if dx < 0 then 3 else -3),
			7.4,
			DARK,
			Enum.Material.Metal
		)
	end

	local function wagon(dx: number, kind: string)
		part("WagonChassis", Vector3.new(15, 1, 6), dx, 1.7, DARK, Enum.Material.Metal)
		if kind == "box" then
			part(
				"BoxBody",
				Vector3.new(14.4, 6, 5.8),
				dx,
				5.2,
				Color3.fromRGB(120, 70, 46),
				Enum.Material.Metal
			)
			part("BoxDoor", Vector3.new(0.4, 4.4, 3), dx, 5, Color3.fromRGB(80, 48, 32), nil)
		elseif kind == "tank" then
			local tank = part(
				"TankBody",
				Vector3.new(14, 5.4, 5.4),
				dx,
				5,
				Color3.fromRGB(168, 170, 172),
				Enum.Material.Metal
			)
			tank.Shape = Enum.PartType.Cylinder
		elseif kind == "flat" then
			part(
				"FlatDeck",
				Vector3.new(14.4, 0.6, 5.8),
				dx,
				2.5,
				Color3.fromRGB(96, 70, 52),
				Enum.Material.Wood
			)
			for i = 0, 2 do
				part(
					"Crate",
					Vector3.new(3.6, 3.6, 3.6),
					dx - 4.6 + i * 4.6,
					4.6,
					Color3.fromRGB(190, 150, 70),
					Enum.Material.Wood
				)
			end
		else -- hopper
			part(
				"HopperBody",
				Vector3.new(14.4, 4.6, 5.8),
				dx,
				4.6,
				Color3.fromRGB(214, 176, 60),
				Enum.Material.Metal
			)
			part(
				"HopperLoad",
				Vector3.new(12, 1.4, 4.6),
				dx,
				7.4,
				Color3.fromRGB(40, 38, 36),
				Enum.Material.Slate
			)
		end
	end

	loco(-39)
	wagon(-24, "box")
	wagon(-8, "flat")
	wagon(8, "tank")
	wagon(24, "hopper")
	loco(39)

	model.WorldPivot = CFrame.new(startX, 0, z)
	local span = LiveWorld.RAIL_X1 - LiveWorld.RAIL_X0 - LiveWorld.TRAIN_HALF * 2 - 16
	local lastFlash = false
	table.insert(movers, {
		position = Vector3.new((LiveWorld.RAIL_X0 + LiveWorld.RAIL_X1) / 2, 0, z),
		radius = 700,
		update = function(t: number)
			-- Ping-pong: 0..span east, span..0 west, with a short pause at each end.
			local pause = 6
			local leg = span / LiveWorld.TRAIN_SPEED
			local cycle = (leg + pause) * 2
			local phase = t % cycle
			local fraction: number
			if phase < leg then
				fraction = phase / leg
			elseif phase < leg + pause then
				fraction = 1
			elseif phase < leg * 2 + pause then
				fraction = 1 - (phase - leg - pause) / leg
			else
				fraction = 0
			end
			local x = startX + span * fraction
			model:PivotTo(CFrame.new(x, 0, z))
			local near = math.abs(x - LiveWorld.CROSSING_X) < 95
			if near then
				local on = math.floor(t * 2) % 2 == 0
				for i, lamp in lampParts do
					local lit = if (i % 2 == 0) == on then true else false
					lamp.Color = if lit
						then Color3.fromRGB(255, 40, 30)
						else Color3.fromRGB(90, 24, 20)
					lamp.Material = if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
				end
				lastFlash = true
			elseif lastFlash then
				lastFlash = false
				for _, lamp in lampParts do
					lamp.Color = Color3.fromRGB(90, 24, 20)
					lamp.Material = Enum.Material.SmoothPlastic
				end
			end
		end,
	})
end

-- Wind farm -------------------------------------------------------------------------------------------------------

local function buildWindFarm(map: Instance)
	local buildings = map:FindFirstChild("Buildings") :: Instance
	local props = map:FindFirstChild("Props") :: Instance

	local model = Instance.new("Model")
	model.Name = "Building_WindFarm"
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", "WindFarm")
	CollectionService:AddTag(model, "WindFarm")
	model.Parent = buildings

	local spots = {
		Vector3.new(20, 0, 980),
		Vector3.new(95, 0, 1030),
		Vector3.new(170, 0, 985),
		Vector3.new(245, 0, 1035),
		Vector3.new(320, 0, 990),
		Vector3.new(395, 0, 1040),
	}
	for index, base in spots do
		Props.cylinder(
			model,
			"Tower",
			44,
			3.2,
			base,
			Color3.fromRGB(226, 228, 230),
			{ collide = true, query = true, material = Enum.Material.Metal }
		)
		solid(
			model,
			"Nacelle",
			Vector3.new(4, 3.2, 8),
			base + Vector3.new(0, 45.6, 0),
			Color3.fromRGB(226, 228, 230),
			Enum.Material.Metal
		)
		local rotor = Instance.new("Model")
		rotor.Name = "Rotor" .. index
		rotor.Parent = props
		local hub = base + Vector3.new(0, 45.6, -5)
		decor(rotor, "Hub", Vector3.new(2.4, 2.4, 2.4), hub, DARK, Enum.Material.Metal)
		for blade = 0, 2 do
			local angle = math.rad(blade * 120)
			local b = decor(
				rotor,
				"Blade",
				Vector3.new(1.2, 22, 0.5),
				hub + Vector3.new(math.sin(angle) * 11.5, math.cos(angle) * 11.5, -0.6),
				Color3.fromRGB(240, 240, 240),
				Enum.Material.SmoothPlastic
			)
			b.CFrame = CFrame.new(b.Position) * CFrame.Angles(0, 0, -angle)
		end
		rotor.WorldPivot = CFrame.new(hub)
		local speed = 0.9 + (index % 3) * 0.25
		table.insert(movers, {
			position = base,
			radius = 600,
			update = function(t: number)
				rotor:PivotTo(CFrame.new(hub) * CFrame.Angles(0, 0, t * speed))
			end,
		})
	end
end

-- Balloons ----------------------------------------------------------------------------------------------------------

local function buildBalloons(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local palette = {
		{ Color3.fromRGB(214, 70, 60), Color3.fromRGB(240, 220, 120) },
		{ Color3.fromRGB(60, 140, 200), Color3.fromRGB(236, 234, 226) },
		{ Color3.fromRGB(240, 170, 50), Color3.fromRGB(110, 78, 52) },
	}
	local homes =
		{ Vector3.new(-150, 170, 200), Vector3.new(120, 200, 270), Vector3.new(300, 160, 110) }
	for index, home in homes do
		local balloon = Instance.new("Model")
		balloon.Name = "Balloon" .. index
		balloon.Parent = props
		local envelope = decor(
			balloon,
			"Envelope",
			Vector3.new(34, 34, 34),
			home,
			palette[index][1],
			Enum.Material.SmoothPlastic
		)
		envelope.Shape = Enum.PartType.Ball
		Props.cylinder(
			balloon,
			"Band",
			3,
			34.4,
			home + Vector3.new(0, -3.5, 0),
			palette[index][2],
			{ material = Enum.Material.SmoothPlastic }
		)
		decor(
			balloon,
			"Basket",
			Vector3.new(5, 3.6, 5),
			home + Vector3.new(0, -26, 0),
			palette[index][2],
			Enum.Material.Wood
		)
		for _, dx in { -1.8, 1.8 } do
			decor(
				balloon,
				"Rope",
				Vector3.new(0.2, 12, 0.2),
				home + Vector3.new(dx * 2.6, -17, 0),
				DARK,
				nil
			)
		end
		balloon.WorldPivot = CFrame.new(home)
		local phase = index * 2.1
		table.insert(movers, {
			position = home,
			radius = 900,
			update = function(t: number)
				local drift = Vector3.new(
					math.cos(t * 0.05 + phase) * 40,
					math.sin(t * 0.4 + phase) * 4,
					math.sin(t * 0.05 + phase) * 40
				)
				balloon:PivotTo(CFrame.new(home + drift) * CFrame.Angles(0, t * 0.05 + phase, 0))
			end,
		})
	end
end

function LiveWorld.build(map: Instance)
	table.clear(movers)
	table.clear(lampParts)
	buildRail(map)
	buildCrossing(map)
	buildStation(map)
	buildTrain(map)
	buildWindFarm(map)
	buildBalloons(map)
	startLoop()
end

return LiveWorld
