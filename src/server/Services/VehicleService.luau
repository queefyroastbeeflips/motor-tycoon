--!strict
-- VehicleService: gray-box drivable starter pickup built from Parts and constraints.
--   * Rear wheels: HingeConstraint motors. Front wheels: servo-steered knuckles.
--   * Driven from VehicleSeat input on the server each Heartbeat. Roblox gives the seated driver
--     network ownership of the assembly, so driving feels responsive for them.
--   * Owner-only seat, plus players the owner has trusted (flag plotAccess, Config/Permissions).
--
-- STATUS: first draft. Tuning numbers (speed, torque, friction) are guesses to be adjusted by
-- driving it in Studio. Direction signs are constants below in case a wheel spins backwards.
-- The server must still validate anything valuable (cargo, money); never trust vehicle physics.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Items = require(script.Parent.Items)
local TradeLocks = require(script.Parent.TradeLocks)
local TruckStock = require(script.Parent.TruckStock)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Materials = require(game:GetService("ReplicatedStorage").Shared.Config.Materials)
local Vehicles = require(game:GetService("ReplicatedStorage").Shared.Config.Vehicles)
local Terrain = require(game:GetService("ReplicatedStorage").Shared.Config.Terrain)
local Paint = require(game:GetService("ReplicatedStorage").Shared.Config.Paint)
local Community = require(game:GetService("ReplicatedStorage").Shared.Config.Community)
local CarMeshes = require(game:GetService("ReplicatedStorage").Shared.Config.CarMeshes)
local WheelMeshes = require(game:GetService("ReplicatedStorage").Shared.Config.WheelMeshes)
local Permissions = require(game:GetService("ReplicatedStorage").Shared.Config.Permissions)
local Codex = require(game:GetService("ReplicatedStorage").Shared.Config.Codex)
local CargoLook = require(game:GetService("ReplicatedStorage").Shared.Config.CargoLook)
local Trophies = require(game:GetService("ReplicatedStorage").Shared.Config.Trophies)
local Parts = require(game:GetService("ReplicatedStorage").Shared.Config.Parts)
local Recipes = require(game:GetService("ReplicatedStorage").Shared.Config.Recipes)
local PartVisuals = require(script.Parent.PartVisuals)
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
	vizQueued: boolean?, -- a cargo-crate refresh is already scheduled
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

-- C-2: swaps the plain Cab and Bed for the imported car meshes when the flag is on and the ids exist.
-- Any failure (asset not loadable, no permission) leaves the plain body exactly as it was.
local function applyMeshes(
	model: Model,
	chassis: BasePart,
	vehicleId: string,
	paint: Color3
): boolean
	if not Flags.enabled("carMeshes") then
		return false
	end
	local list = CarMeshes.parts(vehicleId)
	if not list then
		return false
	end
	local built: { MeshPart } = {}
	local ok = pcall(function()
		for _, item in list do
			local mesh = game:GetService("AssetService"):CreateMeshPartAsync(item.id)
			local look = CarMeshes.LOOK[item.name]
			mesh.Name = if item.name == "Body" then "BodyMesh" else "Mesh" .. item.name
			mesh.CanCollide = false
			mesh.CanQuery = false
			mesh.Massless = true
			mesh.CastShadow = item.name ~= "LampF" and item.name ~= "LampR"
			mesh.CFrame = chassis.CFrame
				* CFrame.new(item.center[1], item.center[2], item.center[3])
			if look and look.kind == "fixed" and look.color then
				mesh.Color = Color3.fromRGB(look.color[1], look.color[2], look.color[3])
				mesh.Transparency = look.transparency or 0
				if look.neon then
					mesh.Material = Enum.Material.Neon
				end
			else
				mesh.Color = paint
			end
			mesh.Parent = model
			table.insert(built, mesh)
		end
	end)
	if not ok or #built == 0 then
		for _, mesh in built do
			mesh:Destroy()
		end
		return false
	end
	for _, mesh in built do
		local w = Instance.new("WeldConstraint")
		w.Part0 = chassis
		w.Part1 = mesh
		w.Parent = chassis
	end
	for _, name in { "Cab", "Bed" } do
		local plain = model:FindFirstChild(name)
		if plain and plain:IsA("BasePart") then
			plain.Transparency = 1
		end
	end
	return true
end

local function recolorBody(model: Instance, color: Color3)
	local mesh = model:FindFirstChild("BodyMesh")
	if mesh and mesh:IsA("BasePart") then
		mesh.Color = color
	end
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

-- Wheel meshes: tyre, rim and brake disc welded onto the plain cylinder wheel (which turns invisible). Same safety as
-- applyMeshes: flag off, no ids, or any failure leaves the cylinder exactly as it was.
local function dressWheel(wheel: Part, side: number)
	if not Flags.enabled("wheelMeshes") then
		return
	end
	local list = WheelMeshes.parts()
	if not list then
		return
	end
	local built: { MeshPart } = {}
	local ok = pcall(function()
		for _, item in list do
			local mesh = game:GetService("AssetService"):CreateMeshPartAsync(item.id)
			mesh.Name = "Mesh" .. item.name
			mesh.CanCollide = false
			mesh.CanQuery = false
			mesh.Massless = true
			mesh.Color = Color3.fromRGB(item.color[1], item.color[2], item.color[3])
			mesh.Material = if item.material == "Metal"
				then Enum.Material.Metal
				else Enum.Material.SmoothPlastic
			mesh.CFrame = wheel.CFrame
				* CFrame.Angles(0, WheelMeshes.yaw(side), 0)
				* CFrame.new(item.center[1], item.center[2], item.center[3])
			mesh.Parent = wheel.Parent
			table.insert(built, mesh)
		end
	end)
	if not ok or #built == 0 then
		for _, mesh in built do
			mesh:Destroy()
		end
		return
	end
	for _, mesh in built do
		local w = Instance.new("WeldConstraint")
		w.Part0 = wheel
		w.Part1 = mesh
		w.Parent = wheel
	end
	wheel.Transparency = 1
end

-- Visible cargo ----------------------------------------------------------------------------------------
-- Crates in the bed (and on a hitched trailer) show the load. Rebuilt whenever CargoWeight or CargoCapacity
-- change; the colours follow the mix of materials by weight. Visual only: massless, no collision, no queries.
local function clearCargoViz(root: Instance?)
	if not root then
		return
	end
	for _, child in root:GetChildren() do
		if child.Name == "CargoViz" then
			child:Destroy()
		end
	end
end

local function crateColor(materialId: string): Color3
	local def = Materials[materialId]
	if def and def.rare then
		return CargoLook.RARE_COLOR
	end
	return CargoLook.COLORS[materialId] or CargoLook.DEFAULT_COLOR
end

local function refreshCargoViz(v: Vehicle)
	local truckPart = v.model.PrimaryPart
	if not truckPart or not v.model.Parent then
		return
	end
	clearCargoViz(v.model)
	clearCargoViz(v.trailer)

	-- Material mix by weight, in a stable order.
	local ids: { string } = {}
	local totalWeight = 0
	for materialId, qty in v.cargo do
		local def = Materials[materialId]
		if def and qty > 0 and def.weight > 0 then
			table.insert(ids, materialId)
			totalWeight += def.weight * qty
		end
	end
	table.sort(ids)
	local capacity = v.model:GetAttribute("CargoCapacity")
	if totalWeight <= 0 or typeof(capacity) ~= "number" or capacity <= 0 then
		return
	end

	local kind = Vehicles[v.vehicleId].bodyKind
	local width = Vehicles[v.vehicleId].bodyWidth or if kind == "crawler" then 4.4 else 6
	local bedLength = if kind == "flatbed" then 7.5 else 5.5
	local bedZ = if kind == "flatbed" then 2.25 else 3
	local truckSlots = CargoLook.slots(width - 0.6, bedLength, bedZ, CargoLook.SURFACE_Y)
	local trailerSlots: { Vector3 } = {}
	local deck = if v.hitched and v.trailer then v.trailer.PrimaryPart else nil
	if deck then
		trailerSlots = CargoLook.slots(5.2, 8, 0, CargoLook.DECK_TOP_Y)
	end

	local total = #truckSlots + #trailerSlots
	local count =
		CargoLook.crateCount(math.clamp(totalWeight / capacity, 0, 1), total, totalWeight > 0)
	for i = 1, count do
		-- Pick the material whose share of the total weight covers this crate.
		local target = (i - 0.5) / count * totalWeight
		local run = 0
		local pick = ids[#ids]
		for _, materialId in ids do
			run += Materials[materialId].weight * v.cargo[materialId]
			if run >= target then
				pick = materialId
				break
			end
		end
		local onTruck = i <= #truckSlots
		local base = if onTruck then truckPart else deck :: BasePart
		local localPos = if onTruck then truckSlots[i] else trailerSlots[i - #truckSlots]
		local crate = Instance.new("Part")
		crate.Name = "CargoViz"
		crate.Size = CargoLook.CRATE_SIZE
		crate.Color = crateColor(pick)
		crate.Material = if Materials[pick] and Materials[pick].rare
			then Enum.Material.Neon
			else Enum.Material.Metal
		crate.TopSurface = Enum.SurfaceType.Smooth
		crate.BottomSurface = Enum.SurfaceType.Smooth
		crate.Massless = true
		crate.CanCollide = false
		crate.CanQuery = false
		crate.CanTouch = false
		local yaw = math.rad(((i * 37) % 11) - 5)
		crate.CFrame = base.CFrame * CFrame.new(localPos) * CFrame.Angles(0, yaw, 0)
		crate.Parent = if onTruck then v.model else v.trailer
		weld(base, crate)
	end
end

-- Coalesces bursts of cargo changes (a dismantle can add several materials) into one rebuild.
local function queueCargoViz(v: Vehicle)
	if v.vizQueued then
		return
	end
	v.vizQueued = true
	task.defer(function()
		v.vizQueued = false
		refreshCargoViz(v)
	end)
end

-- Trophy mounts -----------------------------------------------------------------------------------------
-- Every Codex id in Config/Trophies the owner has discovered becomes a part on their truck. Rebuilt on spawn and
-- whenever CodexService records a new discovery (VehicleService.refreshTrophies). Visual only.
local function buildTrophies(player: Player, v: Vehicle)
	local chassis = v.model.PrimaryPart
	if not chassis or not v.model.Parent then
		return
	end
	for _, child in v.model:GetChildren() do
		if child.Name == "Trophy" then
			child:Destroy()
		end
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	local halfWidth = (if Vehicles[v.vehicleId].bodyKind == "crawler" then 4.4 else 6) / 2
	local found = 0
	for _, mount in Trophies do
		if data.discoveries[Codex.discoveryKey(mount.id)] == true then
			found += 1
			local sides = if mount.mirror then { -1, 1 } else { 0 }
			for _, side in sides do
				local x = if side == 0 then mount.pos.X else side * (halfWidth + mount.pos.X)
				local part = Instance.new("Part")
				part.Name = "Trophy"
				part:SetAttribute("TrophyId", mount.id)
				part.Size = mount.size
				part.Color = mount.color
				part.Material = mount.material
				part.Transparency = mount.transparency or 0
				part.Shape = mount.shape or Enum.PartType.Block
				part.TopSurface = Enum.SurfaceType.Smooth
				part.BottomSurface = Enum.SurfaceType.Smooth
				part.Massless = true
				part.CanCollide = false
				part.CanQuery = false
				part.CanTouch = false
				part.CFrame = chassis.CFrame * CFrame.new(x, mount.pos.Y, mount.pos.Z)
				part.Parent = v.model
				weld(chassis, part)
			end
		end
	end
	v.model:SetAttribute("Trophies", found)
end

function VehicleService.refreshTrophies(player: Player)
	local v = vehicles[player]
	if v then
		buildTrophies(player, v)
	end
end

-- Plate frame (DETAILS_BOOK 13): the Crew Member frame for group members, or a frame a code gave.
local function applyPlateFrame(player: Player, plate: BasePart)
	local plateGui = plate:FindFirstChild("PlateGui")
	if not plateGui then
		return
	end
	local data = DataService.get(player)
	local color: Color3? = nil
	if typeof(player) == "Instance" and player:GetAttribute("CrewMember") == true then
		color = Community.CREW_FRAME
	elseif data and data.discoveries["plate_code"] then
		color = Community.CODE_FRAME
	end
	local frame = plateGui:FindFirstChild("PlateFrame")
	if not color then
		if frame then
			frame:Destroy()
		end
		return
	end
	if not frame then
		local f = Instance.new("Frame")
		f.Name = "PlateFrame"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Size = UDim2.new(1, -10, 1, -10) -- the stroke draws outside the frame, so keep it inside the plate
		f.BackgroundTransparency = 1
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 5
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = f
		f.Parent = plateGui
		frame = f
	end
	local stroke = (frame :: Instance):FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = color
	end
end

-- Gold plate (7-day daily streak reward) and plate frame, applied to a truck that is already out.
function VehicleService.refreshPlate(player: Player)
	local v = vehicles[player]
	local data = DataService.get(player)
	local plate = if v then v.model:FindFirstChild("Plate") else nil
	if plate and plate:IsA("BasePart") and data and data.discoveries["daily_plate"] then
		plate.Color = Color3.fromRGB(212, 175, 55)
	end
	if plate and plate:IsA("BasePart") then
		applyPlateFrame(player, plate)
	end
end

-- Truck parts -------------------------------------------------------------------------------------------
-- The fitted parts (Config/Parts, saved in data.unlocks) become model attributes that the drive loop reads, plus
-- a look built by PartVisuals. Called on spawn and by PartsService after a purchase or a swap.
local function partAttr(model: Model, name: string, default: number): number
	local value = model:GetAttribute(name)
	return if typeof(value) == "number" then value else default
end

local function bedCapacity(v): number
	return Vehicles[v.vehicleId].maxCargoWeight + partAttr(v.model, "BedBonus", 0)
end

function VehicleService.refreshParts(player: Player)
	local v = vehicles[player]
	local data = DataService.get(player)
	if not v or not data or not v.model.Parent then
		return
	end
	local bonus = if Flags.enabled("recipes")
		then Recipes.bedBonus(data.unlocks, v.vehicleId, Vehicles[v.vehicleId].maxCargoWeight)
		else 0
	v.model:SetAttribute("BedBonus", bonus)
	local trailerRoom = if v.trailer and v.hitched
		then Vehicles.UtilityTrailer.maxCargoWeight
		else 0
	v.model:SetAttribute("CargoCapacity", bedCapacity(v) + trailerRoom)
	local fitted = Parts.fitted(data.unlocks)
	local effects = Parts.effects(fitted)
	v.model:SetAttribute("PartSpeed", effects.speedMult)
	v.model:SetAttribute("PartMud", effects.mudBonus)
	v.model:SetAttribute("PartCargoSlow", effects.cargoSlowdown)
	v.model:SetAttribute("PartTowSlow", effects.towSlowdown)
	PartVisuals.build(v.model, Vehicles[v.vehicleId].bodyKind, fitted)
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
	-- Cargo is not touched: v.cargo is the profile's truckCargo table, so the next truck has it.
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
	RecoveryBuggy = { chassis = Color3.fromRGB(40, 110, 130), cab = Color3.fromRGB(55, 140, 165) },
	HeavyWrecker = { chassis = Color3.fromRGB(150, 30, 30), cab = Color3.fromRGB(190, 50, 45) },
	Flatbed = { chassis = Color3.fromRGB(70, 70, 80), cab = Color3.fromRGB(95, 95, 110) },
	MudCrawler = { chassis = Color3.fromRGB(90, 70, 40), cab = Color3.fromRGB(120, 95, 55) },
	RollbackWrecker = { chassis = Color3.fromRGB(200, 120, 20), cab = Color3.fromRGB(230, 150, 40) },
	DumpTruck = { chassis = Color3.fromRGB(190, 160, 30), cab = Color3.fromRGB(220, 190, 50) },
	DuneBuggy = { chassis = Color3.fromRGB(210, 170, 90), cab = Color3.fromRGB(235, 200, 120) },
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
	local width = def.bodyWidth or if kind == "crawler" then 4.4 else 6 -- the Mud Crawler is narrow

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
	local meshed = applyMeshes(model, chassis, id, colors.cab)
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
	local plateData = DataService.get(player)
	if plateData and plateData.discoveries["daily_plate"] then
		plate.Color = Color3.fromRGB(212, 175, 55) -- 7-day streak reward
	end
	applyPlateFrame(player, plate)

	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2, 1, 2)
	local seatY, seatZ = CarMeshes.seat(id, meshed) -- low and under the roof, so a seated head stays inside the body
	seat.CFrame = base * CFrame.new(0, seatY, seatZ)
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
		dressWheel(wheel, side)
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
		dressWheel(wheel, side)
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
		-- The saved table itself, so every load and unload is already in the profile.
		cargo = (DataService.get(player) or { truckCargo = {} }).truckCargo,
		devOverride = nil,
		connections = {},
	}
	vehicles[player] = vehicle
	for _, attributeName in { "CargoWeight", "CargoCapacity" } do
		table.insert(
			vehicle.connections,
			model:GetAttributeChangedSignal(attributeName):Connect(function()
				queueCargoViz(vehicle)
			end)
		)
	end
	buildTrophies(player, vehicle)
	VehicleService.refreshParts(player)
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
			local data = DataService.get(player)
			-- V2-8: the owner may trust other players to drive.
			local allowed = sitter == player
				or (
					sitter ~= nil
					and data ~= nil
					and Flags.enabled("plotAccess")
					and Permissions.canUse(data.permissions, player.UserId, sitter.UserId)
				)
			if allowed and sitter then
				-- Only an allowed driver gets network ownership while seated; it is released on exit.
				pcall(function()
					seat:SetNetworkOwner(sitter)
				end)
			end
			if not allowed then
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
	-- The gauge would otherwise show the bed alone until the first load or unload.
	v.model:SetAttribute("CargoCapacity", bedCapacity(v) + Vehicles.UtilityTrailer.maxCargoWeight)
	queueCargoViz(v)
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
		local parts = v.model:GetAttribute("PartWeight")
		local total = if typeof(parts) == "number" then parts else 0
		for materialId, qty in v.cargo do
			total += (Materials[materialId] and Materials[materialId].weight or 0) * qty
		end
		if total > Vehicles[v.vehicleId].maxCargoWeight + partAttr(v.model, "BedBonus", 0) then
			return false, "Unload some cargo first: it will not fit in the pickup alone."
		end
		if v.hitch then
			v.hitch:Destroy()
			v.hitch = nil
		end
		v.hitched = false
		v.model:SetAttribute("TrailerHitched", false)
		v.model:SetAttribute("CargoCapacity", bedCapacity(v))
		queueCargoViz(v)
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
	v.model:SetAttribute("CargoCapacity", bedCapacity(v) + Vehicles.UtilityTrailer.maxCargoWeight)
	queueCargoViz(v)
	return true, nil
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
	pcall(function() -- C118: a server move is not a speed or teleport for the log-only guard
		require(script.Parent.MoveGuardService).grace(player)
	end)
	v.model:PivotTo(cf)
	-- Q31: the trailer is its own model joined by a ball socket, so PivotTo would leave it behind. Snap it straight
	-- behind the truck (as re-hitching does); its old relative pose can be twisted after a fall into the gorge.
	local trailer = if v.hitched then v.trailer else nil
	if trailer then
		trailer:PivotTo(cf * CFrame.new(0, -0.2, 13.5))
	end
	local moved: { Model } = { v.model }
	if trailer then
		table.insert(moved, trailer)
	end
	for _, model in moved do
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = Vector3.zero
				part.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end
	v.guard = nil -- the next Heartbeat re-baselines from the new spot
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
	if
		entry.requiresDiscovery and TradeLocks.has(player.UserId, "skin", entry.requiresDiscovery)
	then
		NotifyService.send(player, entry.name .. " is in a trade right now")
		return false
	end
	if entry.requiresItem and not Items.has(data, entry.requiresItem) then
		NotifyService.send(player, entry.name .. " comes from the Paint Crate")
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
		recolorBody(v.model, entry.color)
		if chassis and chassis:IsA("BasePart") then
			chassis.Color = entry.color:Lerp(Color3.new(0, 0, 0), 0.2)
		end
	end
	NotifyService.send(player, "Paint: " .. entry.name)
	return true
end

-- Back to the standard colour (a traded paint left the collection).
function VehicleService.clearPaint(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	for i = 1, #Paint.COLORS do
		data.unlocks[Paint.key(i)] = nil
	end
	DataService.markDirty(player)
	local v = vehicles[player]
	if v then
		local colors = VEHICLE_COLORS[v.vehicleId] or VEHICLE_COLORS.StarterPickup
		local cab = v.model:FindFirstChild("Cab")
		local chassis = v.model:FindFirstChild("Chassis")
		if cab and cab:IsA("BasePart") then
			cab.Color = colors.cab
		end
		recolorBody(v.model, colors.cab)
		if chassis and chassis:IsA("BasePart") then
			chassis.Color = colors.chassis
		end
	end
end

TruckStock.vehicleOf = VehicleService.get

function VehicleService.start()
	-- Takes the truck away before the profile is saved; its cargo is already part of the profile.
	DataService.onBeforeRelease(VehicleService.despawn)
	-- Truck parts shop and remotes (lazy require: PartsService needs VehicleService loaded first).
	require(script.Parent.PartsService).start()
	-- Daily streak (cash, Daily Teal paint, gold plate); lazy so it can call back into VehicleService.refreshPlate.
	require(script.Parent.DailyService).start()
	-- Over-head title tag and the Stats panel (TitleService); lazy for the same reason.
	require(script.Parent.TitleService).start()
	-- Weekly rumour board beside the Contract Board (BulletinService).
	require(script.Parent.BulletinService).start()
	-- Visit a friend's yard prompts on the Yard Office (VisitService).
	require(script.Parent.VisitService).start()
	-- First-sale and other first-time celebrations (CelebrateService).
	require(script.Parent.CelebrateService).start()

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
			-- Fitted parts (PartsService) set these model attributes; stock values when none are fitted.
			local cargoSlow = partAttr(v.model, "PartCargoSlow", MAX_CARGO_SLOWDOWN)
			local towSlow = partAttr(v.model, "PartTowSlow", TOW_SLOWDOWN)
			local speedFactor = 1 - cargoSlow * load
			local towLoad = v.model:GetAttribute("TowLoad") -- a hooked wreck (TowService) drags the truck
			if typeof(towLoad) == "number" then
				speedFactor *= 1 - towSlow * math.clamp(towLoad, 0, 1)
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
					-- Repeated violations: stop looping, reset the vehicle (cargo stays saved).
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
					pos = v.seat.Position
				else
					g.t, g.pos, g.cf = nowT, pos, v.model:GetPivot()
				end
			end
			local mudScale = Workspace:GetAttribute("MudScale")
			local inMud =
				Terrain.inMud(pos.X, pos.Z, if typeof(mudScale) == "number" then mudScale else 1)
			if inMud then
				local offRoad =
					math.min(1, Vehicles[v.vehicleId].offRoad + partAttr(v.model, "PartMud", 0))
				speedFactor *= Terrain.mudSpeedFactor(offRoad)
			end
			speedFactor *= partAttr(v.model, "PartSpeed", 1)
			if v.model:GetAttribute("InMud") ~= inMud then
				v.model:SetAttribute("InMud", inMud)
			end
			local topSpeed = Vehicles[v.vehicleId].topSpeed
			local omega = DRIVE_SIGN * throttle * (topSpeed * speedFactor / WHEEL_RADIUS)
			-- A winched truck with no throttle rolls freely, or the parked motors would fight the cable.
			local free = v.model:GetAttribute("Winching") == true and math.abs(throttle) < 0.05
			for _, motor in v.motors do
				motor.MotorMaxTorque = if free then 0 else MOTOR_TORQUE
				motor.AngularVelocity = omega
			end
			for _, servo in v.servos do
				servo.TargetAngle = STEER_SIGN * steer * STEER_ANGLE
			end
		end
	end)
end

return VehicleService
