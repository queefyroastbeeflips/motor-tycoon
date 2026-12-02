--!strict
-- VehicleService: gray-box drivable starter pickup built from Parts and constraints.
--   * Rear wheels: HingeConstraint motors. Front wheels: servo-steered knuckles.
--   * Driven from VehicleSeat input on the server each Heartbeat. Roblox gives the seated driver
--     network ownership of the assembly, so driving feels responsive for them.
--   * Owner-only seat (trusted friends / employees come later with property permissions).
--
-- STATUS: first draft. Tuning numbers (speed, torque, friction) are guesses to be adjusted by
-- driving it in Studio. Direction signs are constants below in case a wheel spins backwards.
-- The server must still validate anything valuable (cargo, money); never trust vehicle physics.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Materials = require(game:GetService("ReplicatedStorage").Shared.Config.Materials)
local Vehicles = require(game:GetService("ReplicatedStorage").Shared.Config.Vehicles)
local Terrain = require(game:GetService("ReplicatedStorage").Shared.Config.Terrain)
local Paint = require(game:GetService("ReplicatedStorage").Shared.Config.Paint)
local Damage = require(game:GetService("ReplicatedStorage").Shared.Config.Damage)
local Ledger = require(script.Parent.Ledger)
local Codex = require(game:GetService("ReplicatedStorage").Shared.Config.Codex)
local Remotes = require(game:GetService("ReplicatedStorage").Shared.Remotes)

local VehicleService = {}

-- Tuning ------------------------------------------------------------------------------------------
local WHEEL_RADIUS = 1.5
local MAX_SPEED = 55 -- studs/second
local SPEED_TOLERANCE = 2.2 -- flat speed above MAX_SPEED * this counts as a violation (falls/ramps stay legal)
local STRIKE_LIMIT = 5 -- this many violations inside STRIKE_WINDOW seconds resets the vehicle
local STRIKE_WINDOW = 60
local MOTOR_TORQUE = 60000
local STEER_ANGLE = 30 -- degrees at full lock
local STEER_SPEED = 3 -- servo angular speed
local DRIVE_SIGN = -1
local STEER_SIGN = -1
local MAX_CARGO_SLOWDOWN = 0.35 -- top speed lost when the hold is completely full
local TOW_SLOWDOWN = 0.45 -- top speed lost at TowLoad 1 (the heaviest towed wreck)

export type Vehicle = {
	vehicleId: string,
	model: Model,
	seat: VehicleSeat,
	motors: { HingeConstraint },
	servos: { HingeConstraint },
	owner: Player,
	trailer: Model?,
	hitch: BallSocketConstraint?,
	hitched: boolean,
	cargo: { [string]: number },
	health: number, -- R1: 0..100, mirrored to the model attribute Health, saved as discoveries hp_<id>
	lastVel: Vector3?, -- R1: velocity at the previous damage sample (nil = take a fresh baseline)
	lastSampleAt: number?,
	lastHitAt: number?,
	devOverride: { throttle: number, steer: number, untilTime: number }?,
	connections: { RBXScriptConnection },
}

local vehicles: { [Player]: Vehicle } = {}

local function newPart(
	name: string,
	size: Vector3,
	color: Color3,
	cframe: CFrame,
	parent: Instance
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.CFrame = cframe
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function attach(part: BasePart, local_cf: CFrame, name: string): Attachment
	local a = Instance.new("Attachment")
	a.Name = name
	a.CFrame = local_cf
	a.Parent = part
	return a
end

local function makeWheel(name: string, cframe: CFrame, parent: Instance): Part
	local wheel = newPart(
		name,
		Vector3.new(1, WHEEL_RADIUS * 2, WHEEL_RADIUS * 2),
		Color3.fromRGB(25, 25, 25),
		cframe,
		parent
	)
	wheel.Shape = Enum.PartType.Cylinder -- cylinder axis is the part's X axis
	wheel.Material = Enum.Material.Rubber
	wheel.CustomPhysicalProperties = PhysicalProperties.new(1, 2, 0.1, 1, 1)
	return wheel
end

-- R1: health is saved per vehicle type in discoveries["hp_<id>"] (only while below 100), so a respawn at the
-- garage does not repair the truck. discoveries is typed as booleans; health is a number, hence the cast.
local function healthKey(vehicleId: string): string
	return "hp_" .. vehicleId
end

local function savedHealth(player: Player, vehicleId: string): number
	local data = DataService.get(player)
	local value = if data then (data.discoveries :: any)[healthKey(vehicleId)] else nil
	if typeof(value) == "number" and value == value then
		return math.clamp(value, 0, 100)
	end
	return 100
end

local function storeHealth(player: Player, vehicleId: string, health: number)
	local data = DataService.get(player)
	if not data then
		return
	end
	(data.discoveries :: any)[healthKey(vehicleId)] = if health >= 100 then nil else health
	DataService.markDirty(player)
end

function VehicleService.get(player: Player): Vehicle?
	return vehicles[player]
end

function VehicleService.despawn(player: Player)
	local v = vehicles[player]
	if not v then
		return
	end
	for _, c in v.connections do
		c:Disconnect()
	end
	-- Never lose cargo: hand it back to the owner's inventory when the vehicle goes away.
	for materialId, qty in v.cargo do
		EconomyService.addMaterial(player, materialId, qty)
	end
	v.cargo = {}
	if v.trailer then
		v.trailer:Destroy()
	end
	v.model:Destroy()
	vehicles[player] = nil
end

local VEHICLE_COLORS: { [string]: { chassis: Color3, cab: Color3 } } = {
	StarterPickup = { chassis = Color3.fromRGB(170, 40, 40), cab = Color3.fromRGB(190, 55, 55) },
	HeavyPickup = { chassis = Color3.fromRGB(50, 70, 110), cab = Color3.fromRGB(65, 90, 135) },
	Offroad4x4 = { chassis = Color3.fromRGB(60, 100, 50), cab = Color3.fromRGB(80, 125, 65) },
	TowTruck = { chassis = Color3.fromRGB(190, 120, 20), cab = Color3.fromRGB(230, 150, 30) },
	Flatbed = { chassis = Color3.fromRGB(70, 70, 80), cab = Color3.fromRGB(95, 95, 110) },
	MudCrawler = { chassis = Color3.fromRGB(90, 70, 40), cab = Color3.fromRGB(120, 95, 55) },
}

-- groundCFrame: where the pickup's ground contact point should be, facing the front (-Z).
function VehicleService.spawnPickup(player: Player, groundCFrame: CFrame, vehicleId: string?)
	VehicleService.despawn(player)
	local id = vehicleId or "StarterPickup"
	local colors = VEHICLE_COLORS[id] or VEHICLE_COLORS.StarterPickup
	local profile = DataService.get(player)
	local paintIndex = if profile then Paint.activeIndex(profile.unlocks) else nil
	if paintIndex then
		local painted = Paint.COLORS[paintIndex].color
		colors = { chassis = painted:Lerp(Color3.new(0, 0, 0), 0.2), cab = painted }
	end

	local model = Instance.new("Model")
	model.Name = id .. "_" .. player.Name
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("VehicleType", id)

	local def = Vehicles[id] or Vehicles.StarterPickup
	local kind = def.bodyKind
	local width = if kind == "crawler" then 4.4 else 6 -- the Mud Crawler is narrow

	local base = groundCFrame * CFrame.new(0, WHEEL_RADIUS + 1, 0)
	local chassis = newPart("Chassis", Vector3.new(width, 1, 12), colors.chassis, base, model)
	chassis.CustomPhysicalProperties = PhysicalProperties.new(2, 0.3, 0, 1, 1)
	model.PrimaryPart = chassis

	-- Visual body (massless so it does not change handling), welded to the chassis.
	local cab = newPart(
		"Cab",
		Vector3.new(width, 3.5, 5),
		colors.cab,
		base * CFrame.new(0, 2.25, -3),
		model
	)
	cab.Massless = true
	cab.CanCollide = false
	weld(chassis, cab)
	local bedLength = if kind == "flatbed" then 7.5 else 5.5
	local bed = newPart(
		"Bed",
		Vector3.new(width, 0.6, bedLength),
		Color3.fromRGB(90, 90, 95),
		base * CFrame.new(0, 0.8, if kind == "flatbed" then 2.25 else 3),
		model
	)
	bed.Massless = true
	weld(chassis, bed)
	if kind == "tow" then
		-- Rear boom with a hook point (W2 hooks wrecks here) and a beacon.
		local boom = newPart(
			"TowBoom",
			Vector3.new(0.8, 0.8, 4),
			Color3.fromRGB(40, 40, 40),
			base * CFrame.new(0, 1.6, 6.5),
			model
		)
		boom.Massless = true
		boom.CanCollide = false
		weld(chassis, boom)
		attach(chassis, CFrame.new(0, 0.2, 8.6), "TowHook")
		local beacon = newPart(
			"Beacon",
			Vector3.new(1, 0.6, 1),
			Color3.fromRGB(255, 170, 0),
			base * CFrame.new(0, 4.2, -3),
			model
		)
		beacon.Material = Enum.Material.Neon
		beacon.Massless = true
		beacon.CanCollide = false
		weld(chassis, beacon)
	elseif kind == "flatbed" then
		for _, side in { -1, 1 } do
			local stake = newPart(
				"Stake" .. side,
				Vector3.new(0.3, 1.2, 7.5),
				Color3.fromRGB(110, 110, 120),
				base * CFrame.new(side * (width / 2 - 0.15), 1.6, 2.25),
				model
			)
			stake.Massless = true
			weld(chassis, stake)
		end
	end

	-- License plate on the rear (+Z) showing the player's name.
	local plate = newPart(
		"Plate",
		Vector3.new(3.2, 0.9, 0.2),
		Color3.fromRGB(240, 240, 235),
		base * CFrame.new(0, 0.2, 6.1),
		model
	)
	plate.Massless = true
	plate.CanCollide = false
	weld(chassis, plate)
	local plateGui = Instance.new("SurfaceGui")
	plateGui.Name = "PlateGui"
	plateGui.Face = Enum.NormalId.Back
	plateGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	plateGui.PixelsPerStud = 50
	plateGui.Parent = plate
	local plateText = Instance.new("TextLabel")
	plateText.Size = UDim2.fromScale(1, 1)
	plateText.BackgroundTransparency = 1
	plateText.TextColor3 = Color3.fromRGB(20, 20, 30)
	plateText.TextScaled = true
	plateText.Font = Enum.Font.GothamBold
	plateText.Text = string.upper(string.sub(player.Name, 1, 10))
	plateText.Parent = plateGui

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2, 1, 2)
	seat.CFrame = base * CFrame.new(0, 1.3, -2.5)
	seat.MaxSpeed = 0 -- we drive with constraints, not the seat's built-in movers
	seat.Torque = 0
	seat.TurnSpeed = 0
	seat.Massless = true
	seat.Parent = model
	weld(chassis, seat)

	local motors: { HingeConstraint } = {}
	local servos: { HingeConstraint } = {}
	local wheelY = -1.0
	local halfTrack = width / 2 + 0.9
	local halfBase = 4

	-- Rear drive wheels.
	for _, side in { -1, 1 } do
		local pos = Vector3.new(side * halfTrack, wheelY, halfBase)
		local wheel = makeWheel("RearWheel" .. side, base * CFrame.new(pos), model)
		local a0 = attach(chassis, CFrame.new(pos), "RearAxle" .. side)
		local a1 = attach(wheel, CFrame.new(), "Hub")
		local motor = Instance.new("HingeConstraint")
		motor.ActuatorType = Enum.ActuatorType.Motor
		motor.MotorMaxTorque = MOTOR_TORQUE
		motor.MotorMaxAcceleration = 200
		motor.AngularVelocity = 0
		motor.Attachment0 = a0
		motor.Attachment1 = a1
		motor.Parent = wheel
		table.insert(motors, motor)
	end

	-- Front wheels: chassis -(servo, vertical axis)-> knuckle -(free hinge)-> wheel.
	for _, side in { -1, 1 } do
		local pos = Vector3.new(side * halfTrack, wheelY, -halfBase)
		local knuckle = newPart(
			"Knuckle" .. side,
			Vector3.new(0.6, 0.6, 0.6),
			Color3.fromRGB(80, 80, 80),
			base * CFrame.new(pos),
			model
		)
		knuckle.CanCollide = false
		local up = CFrame.Angles(0, 0, math.rad(90)) -- rotates the hinge axis from X to Y
		local c0 = attach(chassis, CFrame.new(pos) * up, "SteerPivot" .. side)
		local k0 = attach(knuckle, up, "SteerPivot")
		local servo = Instance.new("HingeConstraint")
		servo.ActuatorType = Enum.ActuatorType.Servo
		servo.ServoMaxTorque = MOTOR_TORQUE
		servo.AngularSpeed = STEER_SPEED
		servo.LimitsEnabled = true
		servo.LowerAngle = -STEER_ANGLE
		servo.UpperAngle = STEER_ANGLE
		servo.TargetAngle = 0
		servo.Attachment0 = c0
		servo.Attachment1 = k0
		servo.Parent = knuckle
		table.insert(servos, servo)

		local wheel = makeWheel("FrontWheel" .. side, base * CFrame.new(pos), model)
		local k1 = attach(knuckle, CFrame.new(), "WheelHub")
		local w1 = attach(wheel, CFrame.new(), "Hub")
		local free = Instance.new("HingeConstraint")
		free.ActuatorType = Enum.ActuatorType.None
		free.Attachment0 = k1
		free.Attachment1 = w1
		free.Parent = wheel
	end

	model.Parent = Workspace

	local vehicle: Vehicle = {
		vehicleId = id,
		model = model,
		seat = seat,
		motors = motors,
		servos = servos,
		owner = player,
		trailer = nil,
		hitch = nil,
		hitched = false,
		cargo = {},
		health = savedHealth(player, id),
		devOverride = nil,
		connections = {},
	}
	model:SetAttribute("Health", vehicle.health)
	vehicles[player] = vehicle
	ObjectiveService.report(player, "get_pickup")

	pcall(function()
		seat:SetNetworkOwner(nil) -- server owns it until the owner sits
	end)

	-- Owner-only seat.
	table.insert(
		vehicle.connections,
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local humanoid = seat.Occupant
			if not humanoid then
				-- Empty vehicle: the server owns the physics so nobody can steer it remotely.
				pcall(function()
					seat:SetNetworkOwner(nil)
				end)
				return
			end
			local sitter = Players:GetPlayerFromCharacter(humanoid.Parent)
			if sitter == player then
				-- Only the owner-driver gets network ownership while seated; it is released on exit.
				pcall(function()
					seat:SetNetworkOwner(player)
				end)
			end
			if sitter ~= player then
				seat.Disabled = true
				task.defer(function()
					humanoid.Sit = false
				end)
				task.delay(1, function()
					if seat.Parent then
						seat.Disabled = false
					end
				end)
			end
		end)
	)
	return vehicle
end

-- Attaches a gray-box utility trailer behind the player's pickup via a ball-socket hitch.
function VehicleService.spawnTrailer(player: Player)
	local v = vehicles[player]
	if not v then
		return nil
	end
	if v.trailer then
		v.trailer:Destroy()
		v.trailer = nil
	end
	local truckBase = v.model.PrimaryPart.CFrame
	local TR = 1.2 -- trailer wheel radius
	local model = Instance.new("Model")
	model.Name = "UtilityTrailer_" .. player.Name
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("VehicleType", "UtilityTrailer")

	local deck = newPart(
		"Deck",
		Vector3.new(6, 0.6, 8),
		Color3.fromRGB(80, 80, 90),
		truckBase * CFrame.new(0, -0.2, 13.5),
		model
	)
	deck.CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1)
	model.PrimaryPart = deck
	local tongue = newPart(
		"Tongue",
		Vector3.new(0.6, 0.6, 3),
		Color3.fromRGB(60, 60, 60),
		truckBase * CFrame.new(0, -0.2, 8),
		model
	)
	tongue.CanCollide = false
	tongue.Massless = true
	weld(deck, tongue)

	-- Side rails so cargo visually sits in something.
	for _, side in { -1, 1 } do
		local rail = newPart(
			"Rail" .. side,
			Vector3.new(0.4, 1, 8),
			Color3.fromRGB(110, 110, 120),
			deck.CFrame * CFrame.new(side * 2.8, 0.8, 0),
			model
		)
		rail.Massless = true
		weld(deck, rail)
	end

	for _, side in { -1, 1 } do
		local wheel = newPart(
			"TrailerWheel" .. side,
			Vector3.new(0.8, TR * 2, TR * 2),
			Color3.fromRGB(25, 25, 25),
			deck.CFrame * CFrame.new(side * 3.5, -1.1, 0),
			model
		)
		wheel.Shape = Enum.PartType.Cylinder
		wheel.Material = Enum.Material.Rubber
		wheel.CustomPhysicalProperties = PhysicalProperties.new(1, 2, 0.1, 1, 1)
		local a0 = attach(deck, CFrame.new(side * 3.5, -1.1, 0), "AxleAttach" .. side)
		local a1 = attach(wheel, CFrame.new(), "Hub")
		local hinge = Instance.new("HingeConstraint")
		hinge.ActuatorType = Enum.ActuatorType.None
		hinge.Attachment0 = a0
		hinge.Attachment1 = a1
		hinge.Parent = wheel
	end

	-- Hitch: truck rear <-> trailer tongue tip.
	local hitchTruck = attach(v.model.PrimaryPart, CFrame.new(0, -0.2, 6.5), "HitchBall")
	local hitchTongue = attach(tongue, CFrame.new(0, 0, -1.5), "HitchSocket")
	local ball = Instance.new("BallSocketConstraint")
	ball.LimitsEnabled = true
	ball.UpperAngle = 50
	ball.TwistLimitsEnabled = true
	ball.TwistLowerAngle = -8
	ball.TwistUpperAngle = 8
	ball.Attachment0 = hitchTruck
	ball.Attachment1 = hitchTongue
	ball.Parent = tongue
	v.hitch = ball
	v.hitched = true

	-- Hitch toggle prompt on the tongue (owner only).
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Unhitch"
	prompt.ObjectText = "Utility trailer"
	prompt.KeyboardKeyCode = Enum.KeyCode.T
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = tongue
	RateLimit.connectPrompt(prompt, "VehicleService.prompt", function(who: Player)
		if who ~= player then
			return
		end
		local ok, reason = VehicleService.toggleHitch(player)
		if not ok and reason then
			NotifyService.send(player, reason)
		end
		prompt.ActionText = if v.hitched then "Unhitch" else "Hitch"
	end)

	model.Parent = Workspace
	v.trailer = model
	v.model:SetAttribute("TrailerHitched", true)
	return model
end

local REHITCH_RANGE = 18

-- Unhitches (leaves the trailer where it is) or re-hitches (snaps it behind the pickup if close).
-- Unhitching is refused while the cargo would not fit in the pickup alone.
function VehicleService.toggleHitch(player: Player): (boolean, string?)
	local v = vehicles[player]
	if not v or not v.trailer then
		return false, "You have no trailer."
	end
	local truck = v.model.PrimaryPart :: BasePart
	local trailer = v.trailer
	local deck = trailer.PrimaryPart :: BasePart
	if v.hitched then
		local total = 0
		for materialId, qty in v.cargo do
			total += (Materials[materialId] and Materials[materialId].weight or 0) * qty
		end
		if total > Vehicles[v.vehicleId].maxCargoWeight then
			return false, "Unload some cargo first: it will not fit in the pickup alone."
		end
		if v.hitch then
			v.hitch:Destroy()
			v.hitch = nil
		end
		v.hitched = false
		v.model:SetAttribute("TrailerHitched", false)
		v.model:SetAttribute("CargoCapacity", Vehicles[v.vehicleId].maxCargoWeight)
		return true, nil
	end
	local hitchPoint = truck.CFrame * CFrame.new(0, -0.2, 6.5)
	if (deck.Position - hitchPoint.Position).Magnitude > REHITCH_RANGE then
		return false, "Bring the pickup's rear closer to the trailer."
	end
	-- Snap the trailer straight behind the truck, then recreate the ball socket.
	trailer:PivotTo(truck.CFrame * CFrame.new(0, -0.2, 13.5))
	deck.AssemblyLinearVelocity = Vector3.zero
	deck.AssemblyAngularVelocity = Vector3.zero
	local tongue = trailer:FindFirstChild("Tongue") :: BasePart
	local hitchTruck = truck:FindFirstChild("HitchBall") :: Attachment
	local hitchTongue = tongue:FindFirstChild("HitchSocket") :: Attachment
	local ball = Instance.new("BallSocketConstraint")
	ball.LimitsEnabled = true
	ball.UpperAngle = 50
	ball.TwistLimitsEnabled = true
	ball.TwistLowerAngle = -8
	ball.TwistUpperAngle = 8
	ball.Attachment0 = hitchTruck
	ball.Attachment1 = hitchTongue
	ball.Parent = tongue
	v.hitch = ball
	v.hitched = true
	v.model:SetAttribute("TrailerHitched", true)
	v.model:SetAttribute(
		"CargoCapacity",
		Vehicles[v.vehicleId].maxCargoWeight + Vehicles.UtilityTrailer.maxCargoWeight
	)
	return true, nil
end

-- R1: remove health from a vehicle (server computed), mirror it to the model and save it. Returns the points lost.
local function applyDamage(v: Vehicle, points: number): number
	local lost = math.min(v.health, points)
	if lost <= 0 then
		return 0
	end
	v.health -= lost
	v.model:SetAttribute("Health", v.health)
	storeHealth(v.owner, v.vehicleId, v.health)
	return lost
end

-- Studio-only test hook: pretend the truck's velocity changed by deltaV studs/second in one sample.
-- Runs the same deadband and damage path as a real impact.
function VehicleService.devCrash(player: Player, deltaV: number): number
	local v = vehicles[player]
	if not v then
		return 0
	end
	local lost = applyDamage(v, Damage.hit(deltaV))
	return lost
end

-- Repairs the player's truck at the garage. The server checks the distance, charges through the Ledger
-- (kind "repair") and never trusts a client number. A free vehicle (the starter pickup) repairs for nothing.
-- If the player cannot afford a full repair they get as many points as they can pay for.
function VehicleService.repair(player: Player, garagePosition: Vector3): (boolean, string)
	local v = vehicles[player]
	if not v then
		return false, "Get your truck first."
	end
	if (v.seat.Position - garagePosition).Magnitude > Damage.REPAIR_RANGE then
		return false, "Bring your truck closer to the garage."
	end
	local missing = math.ceil(100 - v.health)
	if missing <= 0 then
		return false, "Your truck is in perfect shape."
	end
	local rate = Damage.ratePerPoint(Vehicles[v.vehicleId].price)
	local points = missing
	local cost = 0
	if rate > 0 then
		local data = DataService.get(player)
		local money = if data then data.money else 0
		points = math.min(missing, math.floor(money / rate))
		if points <= 0 then
			return false,
				string.format("Repairs cost $%.1f per point. You cannot afford any.", rate)
		end
		cost = math.ceil(points * rate - 1e-6) -- the epsilon keeps 50 x 0.72 at 36, not 37
		if cost > money or not Ledger.sink(player, "repair", cost) then
			return false, "You cannot afford that repair."
		end
	end
	v.health = math.min(100, v.health + points)
	v.model:SetAttribute("Health", v.health)
	storeHealth(player, v.vehicleId, v.health)
	if cost == 0 then
		return true, "Repaired for free."
	end
	return true, string.format("Repaired %d points for $%d.", points, cost)
end

-- Studio-only test hook: force throttle/steer for a few seconds (ignores real input).
function VehicleService.devDrive(player: Player, throttle: number, steer: number, seconds: number)
	local v = vehicles[player]
	if v then
		v.devOverride = { throttle = throttle, steer = steer, untilTime = os.clock() + seconds }
	end
end

-- Server-side move of a player's vehicle that the speed guard will not undo. Any future server code that
-- teleports a vehicle (garage recall, yard teleport) must use this instead of PivotTo.
function VehicleService.teleport(player: Player, cf: CFrame): boolean
	local v = vehicles[player]
	if not v then
		return false
	end
	v.model:PivotTo(cf)
	v.guard = nil -- the next Heartbeat re-baselines from the new spot
	v.lastVel = nil -- and the move must not look like a crash
	return true
end

-- Saves the paint choice (exactly one unlocks["paint_<n>"] key) and repaints the live truck.
function VehicleService.setPaint(player: Player, index: unknown): boolean
	if typeof(index) ~= "number" or index ~= math.floor(index) then
		return false
	end
	local entry = Paint.COLORS[index]
	local data = DataService.get(player)
	if not entry or not data then
		return false
	end
	if entry.requiresEntries and Codex.countEntries(data.discoveries) < entry.requiresEntries then
		NotifyService.send(
			player,
			string.format("%s needs %d Codex entries", entry.name, entry.requiresEntries)
		)
		return false
	end
	if entry.requiresDiscovery and not data.discoveries[entry.requiresDiscovery] then
		NotifyService.send(player, entry.name .. " is still locked (a hidden reward)")
		return false
	end
	for i = 1, #Paint.COLORS do
		data.unlocks[Paint.key(i)] = nil
	end
	data.unlocks[Paint.key(index)] = true
	DataService.markDirty(player)
	local v = vehicles[player]
	if v then
		local cab = v.model:FindFirstChild("Cab")
		local chassis = v.model:FindFirstChild("Chassis")
		if cab and cab:IsA("BasePart") then
			cab.Color = entry.color
		end
		if chassis and chassis:IsA("BasePart") then
			chassis.Color = entry.color:Lerp(Color3.new(0, 0, 0), 0.2)
		end
	end
	NotifyService.send(player, "Paint: " .. entry.name)
	return true
end

function VehicleService.start()
	-- Runs before the profile is saved, so cargo handed back to the inventory is not lost on leave.
	DataService.onBeforeRelease(VehicleService.despawn)

	local lastPaint: { [Player]: number } = {}
	Remotes.get("SetPaint").OnServerEvent:Connect(function(player: Player, index: unknown)
		if not RateLimit.allow(player, "SetPaint") then
			return
		end
		local now = os.clock()
		if now - (lastPaint[player] or 0) < 0.5 then
			return
		end
		lastPaint[player] = now
		VehicleService.setPaint(player, index)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastPaint[player] = nil
	end)

	RunService.Heartbeat:Connect(function()
		for _, v in vehicles do
			local throttle = v.seat.ThrottleFloat
			local steer = v.seat.SteerFloat
			local o = v.devOverride
			if o then
				if os.clock() < o.untilTime then
					throttle, steer = o.throttle, o.steer
				else
					v.devOverride = nil
				end
			end
			local weight = v.model:GetAttribute("CargoWeight")
			local capacity = v.model:GetAttribute("CargoCapacity")
			local load = 0
			if typeof(weight) == "number" and typeof(capacity) == "number" and capacity > 0 then
				load = math.clamp(weight / capacity, 0, 1)
			end
			local speedFactor = 1 - MAX_CARGO_SLOWDOWN * load
			local towLoad = v.model:GetAttribute("TowLoad") -- a hooked wreck (TowService) drags the truck
			if typeof(towLoad) == "number" then
				speedFactor *= 1 - TOW_SLOWDOWN * math.clamp(towLoad, 0, 1)
			end
			speedFactor *= Damage.speedFactor(v.health)
			-- R1 impact damage: compare the truck's velocity with the sample before. Only a big sudden change
			-- (inside the deadband nothing happens) costs health, and a crash is one hit per cooldown.
			local nowSample = os.clock()
			if nowSample - (v.lastSampleAt or 0) >= Damage.SAMPLE_SECONDS then
				local vel = v.seat.AssemblyLinearVelocity
				local prev = v.lastVel
				v.lastVel = vel
				v.lastSampleAt = nowSample
				if prev and nowSample - (v.lastHitAt or 0) >= Damage.HIT_COOLDOWN then
					local lost = applyDamage(v, Damage.hit((vel - prev).Magnitude))
					if lost > 0 then
						v.lastHitAt = nowSample
						NotifyService.send(
							v.owner,
							string.format("Crash! Truck health %d", v.health)
						)
					end
				end
			end
			local pos = v.seat.Position
			-- Anti-teleport: if the vehicle covers ground faster than physics allows, put it back.
			local nowT = os.clock()
			local g = v.guard
			if not g then
				v.guard = { t = nowT, pos = pos, cf = v.model:GetPivot(), strikes = 0 }
			elseif nowT - g.t >= 0.25 then
				local flat = Vector3.new(pos.X - g.pos.X, 0, pos.Z - g.pos.Z).Magnitude
				local speed = flat / (nowT - g.t)
				if speed > MAX_SPEED * SPEED_TOLERANCE then
					g.strikes += 1
					-- Repeated violations: stop looping, reset the vehicle (cargo goes back to the inventory).
					g.recent = g.recent or {}
					table.insert(g.recent, nowT)
					while g.recent[1] and nowT - g.recent[1] > STRIKE_WINDOW do
						table.remove(g.recent, 1)
					end
					if #g.recent >= STRIKE_LIMIT then
						local ownerPlayer = v.owner
						task.defer(function()
							VehicleService.despawn(ownerPlayer)
							NotifyService.send(ownerPlayer, "Vehicle reset")
						end)
						warn("[VehicleService] vehicle reset after repeated speed violations")
						continue
					end
					v.violations = (v.violations or 0) + 1
					warn(
						string.format(
							"[VehicleService] speed violation #%d: %.0f studs/s, rubber-banding",
							v.violations,
							speed
						)
					)
					v.model:PivotTo(g.cf)
					for _, part in v.model:GetDescendants() do
						if part:IsA("BasePart") and not part.Anchored then
							part.AssemblyLinearVelocity = Vector3.zero
							part.AssemblyAngularVelocity = Vector3.zero
						end
					end
					g.t = nowT
					v.lastVel = nil -- the rubber-band zeroed the velocity, not a crash
					pos = v.seat.Position
				else
					g.t, g.pos, g.cf = nowT, pos, v.model:GetPivot()
				end
			end
			local mudScale = Workspace:GetAttribute("MudScale")
			local inMud =
				Terrain.inMud(pos.X, pos.Z, if typeof(mudScale) == "number" then mudScale else 1)
			if inMud then
				local offRoad = Vehicles[v.vehicleId].offRoad
				speedFactor *= Terrain.mudSpeedFactor(offRoad)
			end
			if v.model:GetAttribute("InMud") ~= inMud then
				v.model:SetAttribute("InMud", inMud)
			end
			local topSpeed = Vehicles[v.vehicleId].topSpeed
			local omega = DRIVE_SIGN * throttle * (topSpeed * speedFactor / WHEEL_RADIUS)
			for _, motor in v.motors do
				motor.AngularVelocity = omega
			end
			for _, servo in v.servos do
				servo.TargetAngle = STEER_SIGN * steer * STEER_ANGLE
			end
		end
	end)
end

return VehicleService
