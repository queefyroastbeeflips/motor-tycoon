--!strict
-- WinchService (BUILD_QUEUE_V2 V2-12). Two uses of one winch:
--   truck: clip your own truck to a post and reel it out of the mud (a real RopeConstraint the server shortens).
--   job:   Recovery Dispatch. Stand at a post and drag the stuck truck in for pay. The stuck truck is anchored and
--          moved by the server, so it can never be flung and its position cannot be faked.
-- The client only sends "hook", "reel" (true or false) and "release". Tension, snapping and pay are decided here.
-- Off unless Flags.winch.
-- Studio: ServerStorage.DevWinch:Fire(player, "cable", cableId) | "mud" | "job" siteId | "info"

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Winch = require(ReplicatedStorage.Shared.Config.Winch)
local Terrain = require(ReplicatedStorage.Shared.Config.Terrain)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local JobService = require(script.Parent.JobService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local VehicleService = require(script.Parent.VehicleService)

local WinchService = {}

local TICK = 0.1
local ANCHOR_TAG = "WinchAnchor" -- any tagged BasePart can anchor a truck (the map lane may tag trees later)
local MAX_RISE = 12 -- studs above the starting height before the winch lets go
local MAX_PULL_SPEED = 35 -- studs per second

type Job = { site: Winch.Site, post: BasePart, wreck: Model?, readyAt: number, user: Player? }
type Session = {
	kind: string, -- "truck" or "job"
	cableId: string,
	reeling: boolean,
	tension: number,
	length: number,
	job: Job?,
	-- truck only
	truck: Model?,
	anchor: BasePart?,
	rope: RopeConstraint?,
	ropeAttachments: { Attachment },
	startY: number,
	stoodAt: Vector3, -- where the player was when they hooked on
}

local sessions: { [Player]: Session } = {}
local jobs: { Job } = {}
local folder: Folder? = nil

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function newPart(
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	parent: Instance
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function label(part: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(190, 44)
	gui.StudsOffset = Vector3.new(0, 5, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 220
	gui.Parent = part
	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.BackgroundTransparency = 1
	textLabel.TextColor3 = Color3.fromRGB(255, 225, 120)
	textLabel.TextStrokeTransparency = 0.3
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextSize = 16
	textLabel.Text = text
	textLabel.Parent = gui
end

local function makePost(name: string, x: number, z: number, parent: Instance): Part
	local post = newPart(
		name,
		Vector3.new(1.2, 6, 1.2),
		CFrame.new(x, 3, z),
		Color3.fromRGB(235, 180, 40),
		parent
	)
	post.Material = Enum.Material.Metal
	CollectionService:AddTag(post, ANCHOR_TAG)
	return post
end

local function wreckParts(site: Winch.Site, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = "Stranded_" .. site.id
	local size = 1 + site.load / 3000
	local base = CFrame.new(site.wreckX, 1.2, site.wreckZ)
		* CFrame.Angles(0, math.rad(25), math.rad(7))
	local body = newPart(
		"Body",
		Vector3.new(4 * size, 1.4 * size, 8 * size),
		base,
		Color3.fromRGB(120, 105, 85),
		model
	)
	newPart(
		"Cab",
		Vector3.new(4 * size, 2 * size, 3 * size),
		base * CFrame.new(0, 1.7 * size, -2 * size),
		Color3.fromRGB(150, 130, 100),
		model
	)
	model.PrimaryPart = body
	label(body, string.format("%s\nrecovery $%d  (load %d)", site.name, site.pay, site.load))
	model.Parent = parent
	return model
end

local function resetJob(job: Job)
	job.user = nil
	if job.wreck then
		job.wreck:Destroy()
		job.wreck = nil
	end
	if folder and os.clock() >= job.readyAt then
		job.wreck = wreckParts(job.site, folder)
	end
end

local function send(player: Player, session: Session?)
	if not session then
		Remotes.get("WinchState"):FireClient(player, { active = false })
		return
	end
	local cable = Winch.cable(session.cableId)
	local job = session.job
	local rating = if cable then cable.rating else 0
	Remotes.get("WinchState"):FireClient(player, {
		active = true,
		tension = session.tension,
		reeling = session.reeling,
		cable = if cable then cable.name else "",
		overload = job ~= nil and job.site.load > rating,
		left = math.max(0, math.ceil(session.length - Winch.DONE_LENGTH)),
	})
end

function WinchService.release(player: Player, message: string?)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	if session.rope then
		session.rope:Destroy()
	end
	for _, attachment in session.ropeAttachments do
		attachment:Destroy()
	end
	if session.truck then
		session.truck:SetAttribute("Winching", nil)
	end
	if session.job then
		resetJob(session.job)
	end
	if player.Parent then
		send(player, nil)
		if message then
			NotifyService.send(player, message)
		end
	end
end

local function snap(player: Player, session: Session)
	local cable = Winch.cable(session.cableId)
	local data = DataService.get(player)
	if data then
		data.unlocks["owned_" .. session.cableId] = nil
		player:SetAttribute("Owned_" .. session.cableId, nil)
		DataService.markDirty(player)
	end
	local name = if cable then cable.name else "cable"
	WinchService.release(player, string.format("SNAP! Your %s broke. Miller's sells more.", name))
end

-- The anchor to clip a truck to: in reach, near, and preferably ahead or behind, so a first pull is not a side pull.
local function nearestAnchor(truck: CFrame): (BasePart?, number)
	local best: BasePart? = nil
	local bestScore = math.huge
	local bestDistance = 0
	for _, anchor in CollectionService:GetTagged(ANCHOR_TAG) do
		if anchor:IsA("BasePart") and anchor:IsDescendantOf(Workspace) then
			local offset = anchor.Position - truck.Position
			local distance = offset.Magnitude
			if distance <= Winch.MAX_LENGTH + 1 and distance > Winch.DONE_LENGTH + 1 then
				local direction = Vector3.new(offset.X, 0, offset.Z).Unit
				local factor = Winch.angleFactor(truck.LookVector:Dot(direction))
				local score = distance * (if factor > 1 then 1.8 else 1)
				if score < bestScore then
					best, bestScore, bestDistance = anchor, score, distance
				end
			end
		end
	end
	return best, bestDistance
end

local function truckInMud(position: Vector3): boolean
	local scale = Workspace:GetAttribute("MudScale")
	return Terrain.inMud(position.X, position.Z, if typeof(scale) == "number" then scale else 1)
end

-- What this player could hook right now: a job at a post beside them, or their own stuck truck.
local function target(player: Player): (string?, Job?, BasePart?, number)
	local root = rootOf(player)
	if not root then
		return nil, nil, nil, 0
	end
	for _, job in jobs do
		if job.wreck and not job.user and flat(root.Position, job.post.Position) <= 10 then
			local humanoid = (player.Character :: Model):FindFirstChildOfClass(
					"Humanoid"
				) :: Humanoid
			if not humanoid.SeatPart then
				return "job", job, nil, flat(job.post.Position, job.wreck:GetPivot().Position)
			end
		end
	end
	local vehicle = VehicleService.get(player)
	local chassis = vehicle and vehicle.model.PrimaryPart
	if
		chassis
		and truckInMud(chassis.Position)
		and (root.Position - chassis.Position).Magnitude <= Winch.TRUCK_RANGE
	then
		local anchor, distance = nearestAnchor(chassis.CFrame)
		if anchor then
			return "truck", nil, anchor, distance
		end
	end
	return nil, nil, nil, 0
end

function WinchService.hook(player: Player)
	if not Flags.enabled("winch") or sessions[player] then
		return
	end
	local data = DataService.get(player)
	if not data then
		return
	end
	local cable = Winch.best(data.unlocks)
	if not cable then
		NotifyService.send(player, "You need a Winch Rope. Miller's Hardware sells it.")
		return
	end
	local kind, job, anchor, length = target(player)
	if not kind then
		NotifyService.send(player, "Nothing to winch here.")
		return
	end
	local session: Session = {
		kind = kind,
		cableId = cable.id,
		reeling = false,
		tension = 0,
		length = length,
		job = job,
		truck = nil,
		anchor = anchor,
		rope = nil,
		ropeAttachments = {},
		startY = 0,
		stoodAt = (rootOf(player) :: BasePart).Position,
	}
	if job then
		job.user = player
		if job.site.load > cable.rating then
			NotifyService.send(player, "That load is too heavy for your " .. cable.name .. "!")
		end
	else
		local vehicle = VehicleService.get(player)
		local chassis = vehicle and vehicle.model.PrimaryPart
		if not vehicle or not chassis or not anchor then
			return
		end
		local towards = chassis.CFrame:PointToObjectSpace(anchor.Position)
		local front = Instance.new("Attachment")
		front.Name = "WinchPoint"
		front.Position = Vector3.new(0, 0, if towards.Z < 0 then -6 else 6) -- nose or tail, whichever faces it
		front.Parent = chassis
		local far = Instance.new("Attachment")
		far.Name = "WinchEnd"
		far.Position = Vector3.new(0, chassis.Position.Y - anchor.Position.Y, 0) -- level with the truck: no lifting
		far.Parent = anchor
		local length0 =
			math.min((front.WorldPosition - far.WorldPosition).Magnitude, Winch.MAX_LENGTH)
		local rope = Instance.new("RopeConstraint")
		rope.Name = "WinchCable"
		rope.Attachment0 = front
		rope.Attachment1 = far
		rope.Length = length0
		rope.Visible = true
		rope.Thickness = 0.25
		rope.Color = BrickColor.new("Black")
		-- No built-in winch motor: it pulled at a quarter of its set speed in Studio. stepTruck shortens Length.
		rope.Parent = chassis
		session.rope = rope
		session.ropeAttachments = { front, far }
		session.truck = vehicle.model
		session.startY = chassis.Position.Y
		session.length = length0
	end
	sessions[player] = session
	send(player, session)
end

function WinchService.reel(player: Player, on: boolean)
	local session = sessions[player]
	if not session then
		return
	end
	session.reeling = on
	if session.rope then
		-- Resting holds the truck where it is (parked motors brake); reeling lets the wheels roll.
		session.rope.Length =
			math.min(Winch.MAX_LENGTH, session.rope.CurrentDistance + (if on then 0 else 0.5))
		if session.truck then
			session.truck:SetAttribute("Winching", if on then true else nil)
		end
	end
	send(player, session)
end

local function finishJob(player: Player, session: Session, job: Job)
	local weather = Workspace:GetAttribute("Weather")
	job.readyAt = os.clock()
		+ Winch.respawnFor(job.site.respawn, if typeof(weather) == "string" then weather else nil)
	local paid = Ledger.source(player, "recovery", job.site.pay)
	if paid then
		DataService.markDirty(player)
		JobService.note(player, "recover", nil, 1)
		pcall(function() -- C91 Good Samaritan, flag goodSamaritan
			local GS = require(game:GetService("ReplicatedStorage").Shared.Config.GoodSamaritan)
			local data = DataService.get(player)
			if not data then
				return
			end
			-- C160: always count the rescue (Legend quest, paint track and titles read it); only the bonus is flagged.
			local n = (data.stats[GS.STAT] or 0) + 1
			data.stats[GS.STAT] = n
			if not Flags.enabled("goodSamaritan") then
				return
			end
			local bonus, titled = GS.rewardFor(n)
			Ledger.source(player, "recovery", bonus)
			if titled then
				require(script.Parent.NotifyService).send(player, "Title earned: Good Samaritan")
			end
		end)
		require(script.Parent.WeeklyRescueService).note(player, 1) -- lazy require like FirstTipService
		require(script.Parent.FirstTipService).report(player, "firstTow") -- lazy: loads after this module
	end
	session.reeling = false
	WinchService.release(
		player,
		if paid then string.format("Recovered! +$%d", job.site.pay) else "Recovered."
	)
end

local function stepJob(player: Player, session: Session, job: Job, dt: number)
	local root = rootOf(player)
	local wreck = job.wreck
	if not root or not wreck then
		WinchService.release(player, "Winch released.")
		return
	end
	if flat(root.Position, job.post.Position) > Winch.POST_RANGE then
		WinchService.release(player, "You walked away from the winch.")
		return
	end
	if session.reeling then
		local pivot = wreck:GetPivot()
		local offset = job.post.Position - pivot.Position
		local direction = Vector3.new(offset.X, 0, offset.Z)
		if direction.Magnitude > 0.01 then
			local move = math.min(
				Winch.reelSpeed(session.cableId, Flags.enabled("winchTiers")) * dt,
				direction.Magnitude
			)
			wreck:PivotTo(pivot + direction.Unit * move)
		end
	end
	session.length = flat(job.post.Position, wreck:GetPivot().Position)
end

local function stepTruck(player: Player, session: Session, dt: number): boolean
	local vehicle = VehicleService.get(player)
	local rope = session.rope
	local root = rootOf(player)
	if not vehicle or vehicle.model ~= session.truck or not rope or not rope.Parent or not root then
		WinchService.release(player, "Winch released.")
		return false
	end
	local chassis = vehicle.model.PrimaryPart :: BasePart
	-- The truck drives away from whoever stands beside it, so staying where you hooked on is fine too.
	if
		(root.Position - chassis.Position).Magnitude > Winch.TRUCK_RANGE
		and (root.Position - session.stoodAt).Magnitude > Winch.TRUCK_RANGE
	then
		WinchService.release(player, "You walked away from the winch.")
		return false
	end
	-- Safety: never let a pull turn into a launch.
	if
		chassis.Position.Y - session.startY > MAX_RISE
		or chassis.AssemblyLinearVelocity.Magnitude > MAX_PULL_SPEED
		or rope.CurrentDistance > Winch.MAX_LENGTH + 4
	then
		WinchService.release(player, "The cable slipped off.")
		return false
	end
	if session.reeling then
		-- Shorten at winch speed, but never far past where the truck is: a snagged truck is not yanked.
		rope.Length = math.max(
			Winch.DONE_LENGTH,
			rope.CurrentDistance - 1.5,
			rope.Length - Winch.reelSpeed(session.cableId, Flags.enabled("winchTiers")) * dt
		)
	end
	session.length = rope.CurrentDistance
	return true
end

function WinchService.step(player: Player, dt: number)
	local session = sessions[player]
	if not session then
		return
	end
	local cable = Winch.cable(session.cableId)
	if not cable then
		WinchService.release(player)
		return
	end
	local ratio = Winch.SELF_LOAD_RATIO
	local factor = 1
	local job = session.job
	if job then
		ratio = job.site.load / cable.rating
		stepJob(player, session, job, dt)
	else
		if not stepTruck(player, session, dt) then
			return
		end
		local vehicle = VehicleService.get(player)
		local chassis = vehicle and vehicle.model.PrimaryPart
		if chassis and session.anchor then
			local to = session.anchor.Position - chassis.Position
			local direction = Vector3.new(to.X, 0, to.Z)
			if direction.Magnitude > 0.01 then
				factor = Winch.angleFactor(chassis.CFrame.LookVector:Dot(direction.Unit))
			end
		end
	end
	if sessions[player] ~= session then
		return
	end
	local weatherNow = Workspace:GetAttribute("Weather")
	factor *= Winch.strainMult(
		if typeof(weatherNow) == "string" then weatherNow else nil,
		Flags.enabled("ropeStrain")
	)
	local meter = Winch.step(session.tension, dt, session.reeling, ratio, factor)
	session.tension = meter.tension
	if meter.snapped then
		snap(player, session)
		return
	end
	if session.length <= Winch.DONE_LENGTH + 0.75 then
		if job then
			finishJob(player, session, job)
		else
			WinchService.release(player, "Winched out.")
		end
		return
	end
	send(player, session)
end

local function build()
	local made = Instance.new("Folder")
	made.Name = "Winching"
	made.Parent = Workspace
	folder = made
	-- Anchor posts round every mud patch, so a stuck truck always has one in reach.
	for _, patch in Terrain.mudPatches do
		local halfW, halfD = patch.width / 2, patch.depth / 2
		for index, offset in { { halfW, 0 }, { -halfW, 0 }, { 0, halfD }, { 0, -halfD } } do
			makePost(
				string.format("Post_%s_%d", patch.name, index),
				patch.x + offset[1],
				patch.z + offset[2],
				made
			)
		end
	end
	for _, site in Winch.SITES do
		local post = makePost("Dispatch_" .. site.id, site.postX + 1.5, site.postZ, made)
		post.Color = Color3.fromRGB(230, 90, 40)
		label(post, "Winch post")
		local job: Job = { site = site, post = post, wreck = nil, readyAt = 0, user = nil }
		table.insert(jobs, job)
	end
	for _, job in jobs do
		resetJob(job)
	end
end

local function clear()
	for player in table.clone(sessions) do
		WinchService.release(player)
	end
	table.clear(jobs)
	if folder then
		folder:Destroy()
		folder = nil
	end
	for _, player in Players:GetPlayers() do
		player:SetAttribute("WinchCanHook", nil)
	end
end

function WinchService.action(player: Player, action: unknown, value: unknown)
	-- Letting go and resting are always accepted: a dropped one could snap a cable.
	local stopping = action == "release" or (action == "reel" and value ~= true)
	if
		not stopping and (not RateLimit.allow(player, "WinchAction") or not Flags.enabled("winch"))
	then
		return
	end
	if action == "release" then
		WinchService.release(player, "Winch released.")
	elseif action == "reel" then
		WinchService.reel(player, value == true)
	elseif action == "hook" then
		WinchService.hook(player)
	end
end

local function devHook()
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevWinch"
	hook.Parent = ServerStorage
	hook.Event:Connect(function(player: Player, action: unknown, value: unknown)
		local data = DataService.get(player)
		if action == "cable" and data and typeof(value) == "string" and Winch.cable(value) then
			data.unlocks["owned_" .. value] = true
			player:SetAttribute("Owned_" .. value, true)
			DataService.markDirty(player)
		elseif action == "mud" then
			-- Your truck in the middle of South Pond, you beside it.
			VehicleService.spawnPickup(player, CFrame.new(45, 0.5, 120))
			if player.Character then
				pcall(function() -- C78: tell the move guard this is a server move
					require(script.Parent.MoveGuardService).graceChar(player.Character)
				end)
				player.Character:PivotTo(CFrame.new(53, 4, 120))
			end
		elseif action == "job" then
			local site = Winch.site(if typeof(value) == "string" then value else "")
			if site and player.Character then
				pcall(function() -- C78: tell the move guard this is a server move
					require(script.Parent.MoveGuardService).graceChar(player.Character)
				end)
				player.Character:PivotTo(CFrame.new(site.postX + 5, 4, site.postZ))
			end
		end
		local kind = target(player)
		local session = sessions[player]
		local vehicle = VehicleService.get(player)
		local chassis = vehicle and vehicle.model.PrimaryPart
		print(
			string.format(
				"[Winch] money %s target %s session %s tension %.0f left %.1f truck %s",
				tostring(data and data.money),
				tostring(kind),
				if session then session.kind else "none",
				if session then session.tension else 0,
				if session then session.length else 0,
				if chassis then tostring(chassis.Position) else "none"
			)
		)
	end)
end

function WinchService.start()
	Remotes.get("WinchAction").OnServerEvent
		:Connect(function(player: Player, action: unknown, value: unknown)
			WinchService.action(player, action, value)
		end)
	Players.PlayerRemoving:Connect(function(player: Player)
		WinchService.release(player)
	end)
	if RunService:IsStudio() then
		devHook()
	end
	task.spawn(function()
		local on = false
		local slow = 0
		while true do
			local dt = task.wait(TICK)
			local enabled = Flags.enabled("winch")
			if enabled ~= on then
				on = enabled
				ReplicatedStorage:SetAttribute("WinchActive", if on then true else nil)
				if on then
					build()
				else
					clear()
				end
			end
			if not on then
				continue
			end
			for player in table.clone(sessions) do
				local ok, err: any = pcall(function(): ()
					WinchService.step(player, dt)
				end)
				if not ok then
					warn("[Winch] " .. tostring(err))
					WinchService.release(player)
				end
			end
			slow += dt
			if slow < 0.5 then
				continue
			end
			slow = 0
			for _, job in jobs do
				if not job.wreck and os.clock() >= job.readyAt then
					resetJob(job)
				end
			end
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				local kind = if data
						and Winch.best(data.unlocks)
						and not sessions[player]
					then target(player)
					else nil
				player:SetAttribute("WinchCanHook", kind)
			end
		end
	end)
end

return WinchService
