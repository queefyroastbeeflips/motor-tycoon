--!strict
-- TowService (planner W2): hook a whole wreck behind a Tow Truck, drag it home, strip it in a Dismantle Bay.
--   * Towable wrecks: CarWreck, PileupWreck, NightWreck (not Sinister, not event wrecks). Each gets an "R"
--     prompt: "Hook wreck" (needs your Tow Truck, hook point within HOOK_RANGE) / "Unhook" (owner only).
--   * Hooked: the wreck is unanchored, server-simulated, tied to the truck's TowHook with a RopeConstraint.
--     The truck gets a TowLoad attribute that VehicleService turns into a slowdown (like cargo weight).
--   * One hooked wreck per player. Another player cannot take it while it is hooked or sitting in your bay.
--   * Unhooked in the field: returns to its original spot after returnSeconds (3 min). Owner leaving, the
--     truck being despawned, falling out of the world or the rope stretching far returns it at once.
--   * Dismantle Bay (tag "DismantleBay", placed in the yard through PlotService): a hooked wreck of the bay's
--     owner that is backed into the zone is anchored on the pad. SalvageService then pays +25% (non-rare) loot
--     and refuses everyone else. After the final step the wreck goes home and respawns as usual.
--   * V2-6: with physical parts on, a stripped wreck stays as a shell (attribute Shell) that can be hooked and
--     backed onto the owner's Car Crusher (tag "CarCrusher"); CrushService does the rest.
-- Never sold, never duplicated: the model is the same one the field uses, only moved.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local PartWorldService = require(script.Parent.PartWorldService)
local VehicleService = require(script.Parent.VehicleService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local WreckClassService = require(script.Parent.WreckClassService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Flags = require(script.Parent.Parent.Flags)
local TowRules = require(ReplicatedStorage.Shared.Config.TowRules)
local Vehicles = require(ReplicatedStorage.Shared.Config.Vehicles)

local TowService = {}

local TOW_LOAD = { CarWreck = 0.6, PileupWreck = 0.8, NightWreck = 0.6 } -- 0..1, slows the truck
local HOOK_RANGE = 20 -- studs from the TowHook to the wreck centre
local ROPE_LENGTH = 5
local MAX_WRECK_SPEED = 80
local BAY_RANGE = 7 -- flat studs from the pad centre
local KILL_Y = -100
local MAX_ROPE_STRETCH = 80

TowService.returnSeconds = 180 -- unhooked wreck goes home after this long (dev hook can shorten it)
TowService.BAY_BONUS = 1.25

type Tow = {
	model: Model,
	body: BasePart,
	typeId: string,
	home: CFrame,
	state: string, -- "home" | "hooked" | "dropped" | "bay"
	owner: Player?,
	vehicleModel: Model?,
	rope: RopeConstraint?,
	awaySince: number,
	bay: BasePart?,
	bayOwner: Player?,
	prompt: ProximityPrompt,
	locked: boolean?, -- being crushed
}

local tows: { [Model]: Tow } = {}
local byPlayer: { [Player]: Tow } = {}

local function setTowLoad(t: Tow, value: number)
	if t.vehicleModel and t.vehicleModel.Parent then
		t.vehicleModel:SetAttribute("TowLoad", value)
	end
end

local function freeze(body: BasePart)
	body.AssemblyLinearVelocity = Vector3.zero
	body.AssemblyAngularVelocity = Vector3.zero
end

local function dropRope(t: Tow)
	if t.rope then
		t.rope:Destroy()
		t.rope = nil
	end
	local old = t.body:FindFirstChild("TowRope")
	if old then
		old:Destroy()
	end
end

local function refreshPrompt(t: Tow)
	t.prompt.ActionText = if t.state == "hooked" then "Unhook" else "Hook wreck"
	t.prompt.Enabled = t.model:GetAttribute("Depleted") ~= true
		or t.model:GetAttribute("Shell") == true
	t.model:SetAttribute("Away", t.state ~= "home") -- SalvageService waits with the respawn
end

local function isShell(t: Tow): boolean
	return t.model:GetAttribute("Depleted") == true and t.model:GetAttribute("Shell") == true
end

-- Puts the wreck back where it spawned (anchored, stage and mutation untouched).
local function returnHome(t: Tow)
	dropRope(t)
	setTowLoad(t, 0)
	if t.owner and byPlayer[t.owner] == t then
		byPlayer[t.owner] = nil
	end
	t.body.Anchored = true
	freeze(t.body)
	t.body.CustomPhysicalProperties = nil
	t.model:PivotTo(t.home)
	t.state = "home"
	t.owner = nil
	t.vehicleModel = nil
	t.bay = nil
	t.bayOwner = nil
	t.model:SetAttribute("Hooked", false)
	t.model:SetAttribute("BayOwner", nil)
	refreshPrompt(t)
end

-- Places the wreck behind the truck (rope length from the hook) and ties it on.
local function attachBehind(t: Tow, chassis: BasePart)
	dropRope(t)
	t.body.Anchored = false
	-- Wrecks differ in size (V2-14): keep the same gap and ground clearance for each.
	local half = t.body.Size.Z / 2
	local rise = (t.body.Size.Y - 3) / 2
	t.model:PivotTo(chassis.CFrame * CFrame.new(0, rise - 1, 8.6 + ROPE_LENGTH + half))
	freeze(t.body)
	-- Trim parts (night neon, mutation stripes) are anchored decor: weld them on or they stay behind.
	for _, d in t.model:GetDescendants() do
		if d:IsA("BasePart") and d ~= t.body and d.Anchored then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = t.body
			weld.Part1 = d
			weld.Parent = d
			d.CanCollide = false
			d.Massless = true
			d.Anchored = false
		end
	end
	t.body.CustomPhysicalProperties = PhysicalProperties.new(0.4, 0.35, 0, 1, 1)
	local hook = chassis:FindFirstChild("TowHook") :: Attachment?
	if not hook then
		return
	end
	local a1 = Instance.new("Attachment")
	a1.Name = "TowRope"
	a1.CFrame = CFrame.new(0, 0, -half)
	a1.Parent = t.body
	local rope = Instance.new("RopeConstraint")
	rope.Length = ROPE_LENGTH
	rope.Visible = true
	rope.Thickness = 0.4
	rope.Color = BrickColor.new("Black")
	rope.Attachment0 = hook
	rope.Attachment1 = a1
	rope.Parent = t.body
	t.rope = rope
	pcall(function()
		t.body:SetNetworkOwner(nil) -- the server simulates the wreck, so no client can fling it
	end)
end

-- Server rules for the Hook prompt. Returns true, or false + a player-facing reason.
function TowService.tryHook(player: Player, t: Tow): (boolean, string?)
	if t.state == "hooked" then
		return false, "That wreck is already hooked."
	end
	if t.state == "bay" and t.bayOwner ~= player then
		return false, "That wreck is in someone else's bay."
	end
	if t.locked then
		return false, "It is being crushed."
	end
	local depleted = t.model:GetAttribute("Depleted") == true
	if
		(depleted and not (isShell(t) and PartWorldService.active()))
		or t.model:GetAttribute("Sinister") == true
	then
		return false, "You can't tow that."
	end
	if t.model:GetAttribute("EventId") ~= nil then
		return false, "Event wrecks stay on the road. Strip it here."
	end
	local SalvageService = require(script.Parent.SalvageService)
	if SalvageService.claimedByOther(player, t.model) then
		return false, "Someone is working on this."
	end
	if byPlayer[player] then
		return false, "You are already towing a wreck."
	end
	local vehicle = VehicleService.get(player)
	if not vehicle or Vehicles[vehicle.vehicleId].bodyKind ~= "tow" then
		return false, "You need a tow vehicle to hook a wreck."
	end
	local speedFactor = 1
	if Flags.enabled("towRating") then
		local allowed, factor =
			TowRules.check(vehicle.vehicleId, WreckClassService.classOf(t.model))
		if not allowed then
			return false, "Needs a stronger tow vehicle."
		end
		speedFactor = factor
	end
	local chassis = vehicle.model.PrimaryPart
	local hook = if chassis then chassis:FindFirstChild("TowHook") :: Attachment? else nil
	if not chassis or not hook then
		return false, "Your truck has no hook."
	end
	if (t.body.Position - hook.WorldPosition).Magnitude > HOOK_RANGE then
		return false, "Back the truck up closer to the wreck."
	end
	if t.state == "home" then
		t.home = t.body.CFrame
	end
	t.state = "hooked"
	t.owner = player
	t.bay = nil
	t.bayOwner = nil
	t.vehicleModel = vehicle.model
	byPlayer[player] = t
	t.model:SetAttribute("Hooked", true)
	t.model:SetAttribute("BayOwner", nil)
	attachBehind(t, chassis)
	local load = WreckClassService.towLoad(t.model) or TOW_LOAD[t.typeId] or 0.6
	setTowLoad(t, TowRules.loadFor(load, speedFactor))
	refreshPrompt(t)
	return true, nil
end

function TowService.unhook(player: Player): boolean
	local t = byPlayer[player]
	if not t or t.state ~= "hooked" then
		return false
	end
	dropRope(t)
	setTowLoad(t, 0)
	byPlayer[player] = nil
	t.state = "dropped"
	t.owner = nil
	t.vehicleModel = nil
	t.awaySince = os.clock()
	t.model:SetAttribute("Hooked", false)
	refreshPrompt(t)
	return true
end

-- Parks the towed wreck on a yard pad: a Dismantle Bay (whole wreck) or a Car Crusher (stripped shell).
local function intoBay(t: Tow, bay: BasePart, player: Player, crusher: boolean?)
	dropRope(t)
	setTowLoad(t, 0)
	if byPlayer[player] == t then
		byPlayer[player] = nil
	end
	t.state = "bay"
	t.bay = bay
	t.bayOwner = player
	t.owner = nil
	t.vehicleModel = nil
	t.body.Anchored = true
	t.body.CustomPhysicalProperties = nil
	freeze(t.body)
	t.model:PivotTo(
		CFrame.new(bay.Position + Vector3.new(0, bay.Size.Y / 2 + t.body.Size.Y / 2 + 0.05, 0))
	)
	t.model:SetAttribute("Hooked", false)
	t.awaySince = os.clock()
	t.model:SetAttribute("BayOwner", player.UserId)
	refreshPrompt(t)
	if not crusher then
		BadgeAwardService.award(player, "tow_pro")
	end
	NotifyService.send(
		player,
		if crusher
			then "Shell on your Car Crusher. Press Crush."
			else "Wreck in your Dismantle Bay. Strip it for +25% loot."
	)
end

local function setup(model: Instance)
	if not model:IsA("Model") or tows[model] then
		return
	end
	local typeId = model:GetAttribute("SalvageType")
	if typeof(typeId) ~= "string" or not TOW_LOAD[typeId] then
		return
	end
	local body = model.PrimaryPart
	if not body then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TowPrompt"
	prompt.ActionText = "Hook wreck"
	prompt.ObjectText = "Tow Truck"
	prompt.KeyboardKeyCode = Enum.KeyCode.R
	prompt.HoldDuration = 0.8
	prompt.MaxActivationDistance = 22
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, 70)
	prompt.Parent = body
	local t: Tow = {
		model = model,
		body = body,
		typeId = typeId,
		home = body.CFrame,
		state = "home",
		owner = nil,
		vehicleModel = nil,
		rope = nil,
		awaySince = 0,
		bay = nil,
		bayOwner = nil,
		prompt = prompt,
	}
	tows[model] = t
	model:SetAttribute("Towable", true)
	RateLimit.connectPrompt(prompt, "TowService.prompt", function(player: Player)
		if t.state == "hooked" then
			if t.owner == player then
				TowService.unhook(player)
				NotifyService.send(player, "Wreck unhooked. It returns home in 3 minutes.")
			else
				NotifyService.send(player, "That wreck is being towed.")
			end
			return
		end
		local ok, reason = TowService.tryHook(player, t)
		if ok then
			NotifyService.send(
				player,
				if isShell(t)
					then "Shell hooked. Back it onto your Car Crusher."
					else "Wreck hooked. Drive it home to your Dismantle Bay."
			)
		elseif reason then
			NotifyService.send(player, reason)
		end
	end)
	model:GetAttributeChangedSignal("Depleted"):Connect(function()
		if model:GetAttribute("Depleted") == true and t.state ~= "home" then
			if model:GetAttribute("Shell") == true then
				t.awaySince = os.clock() -- the shell stays where it was stripped, ready to hook again
			else
				returnHome(t) -- stripped away from its spot: it respawns at home after the usual time
			end
		end
		refreshPrompt(t)
	end)
	model:GetAttributeChangedSignal("Shell"):Connect(function()
		refreshPrompt(t)
	end)
end

local function returnPlayerWrecks(player: Player)
	for _, t in tows do
		if t.owner == player or t.bayOwner == player then
			returnHome(t)
		end
	end
end

local function step()
	for model, t in tows do
		if not model.Parent then
			-- Despawned under us (dawn takes the Night Wreck): free the truck and say so.
			setTowLoad(t, 0)
			if t.owner and byPlayer[t.owner] == t then
				byPlayer[t.owner] = nil
			end
			local who = t.owner or t.bayOwner
			if who and who.Parent == Players then
				NotifyService.send(who, "Your wreck is gone. The truck is free again.")
			end
			tows[model] = nil
			continue
		end
		local pos = t.body.Position
		if t.state ~= "home" and pos.Y < KILL_Y then
			returnHome(t)
		elseif t.state == "hooked" then
			local owner = t.owner
			local vehicle = if owner then VehicleService.get(owner) else nil
			if
				not owner
				or owner.Parent ~= Players
				or not vehicle
				or vehicle.model ~= t.vehicleModel
			then
				returnHome(t)
				continue
			end
			local chassis = vehicle.model.PrimaryPart :: BasePart
			if (pos - chassis.Position).Magnitude > MAX_ROPE_STRETCH then
				returnHome(t)
				continue
			end
			local v = t.body.AssemblyLinearVelocity
			if v.Magnitude > MAX_WRECK_SPEED then
				t.body.AssemblyLinearVelocity = v.Unit * MAX_WRECK_SPEED
			end
			local shell = isShell(t)
			for _, bay in
				CollectionService:GetTagged(if shell then "CarCrusher" else "DismantleBay")
			do
				if bay:IsA("BasePart") and bay:GetAttribute("OwnerUserId") == owner.UserId then
					local flat = Vector3.new(pos.X - bay.Position.X, 0, pos.Z - bay.Position.Z)
					if flat.Magnitude <= BAY_RANGE then
						intoBay(t, bay, owner, shell)
						break
					end
				end
			end
		elseif t.state == "dropped" then
			if os.clock() - t.awaySince >= TowService.returnSeconds then
				returnHome(t)
			end
		elseif t.state == "bay" then
			local bay = t.bay
			local who = t.bayOwner
			local forgotten = isShell(t)
				and not t.locked
				and os.clock() - t.awaySince >= TowService.returnSeconds
			if not bay or not bay.Parent or not who or who.Parent ~= Players or forgotten then
				returnHome(t)
			end
		end
	end
end

-- The owner's stripped shell standing on this pad, if there is one.
function TowService.shellOn(pad: BasePart, player: Player): Model?
	for model, t in tows do
		if t.state == "bay" and t.bay == pad and t.bayOwner == player and isShell(t) then
			return model
		end
	end
	return nil
end

-- True when a wreck that still has parts on it is standing or being towed over this pad.
function TowService.unstrippedOver(pad: BasePart): boolean
	for _, t in tows do
		local offset = t.body.Position - pad.Position
		if
			t.model:GetAttribute("Depleted") ~= true
			and Vector3.new(offset.X, 0, offset.Z).Magnitude <= BAY_RANGE
		then
			return true
		end
	end
	return false
end

function TowService.lock(model: Model, locked: boolean)
	local t = tows[model]
	if t then
		t.locked = locked
	end
end

-- The crusher used the shell up: nothing is left of it until the wreck respawns at home.
function TowService.consumeShell(model: Model)
	local t = tows[model]
	if t then
		model:SetAttribute("Shell", nil)
		returnHome(t)
	end
end

function TowService.start()
	if not require(script.Parent.Parent.Flags).enabled("towing") then
		return -- kill switch (Flags.towing)
	end
	for _, inst in CollectionService:GetTagged("Salvage") do
		setup(inst)
	end
	CollectionService:GetInstanceAddedSignal("Salvage"):Connect(setup)
	DataService.onBeforeRelease(function(player: Player)
		returnPlayerWrecks(player)
	end)
	task.spawn(function()
		while true do
			task.wait(0.5)
			step()
		end
	end)

	if RunService:IsStudio() then
		-- DevTow(player, action, arg): go [typeId] | hook | unhook | return seconds | tobay | placebay | info
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevTow"
		dev.Parent = ServerStorage
		local last: Tow? = nil
		dev.Event:Connect(function(player: Player, action: string, arg: any)
			if action == "go" then
				local want = if typeof(arg) == "string" then arg else "CarWreck"
				for _, t in tows do
					if
						t.typeId == want
						and t.state == "home"
						and not t.model:GetAttribute("Depleted")
					then
						last = t
						local p = t.body.Position
						-- Truck faces away from the wreck so its rear hook points at it.
						VehicleService.spawnPickup(
							player,
							CFrame.new(p.X, 0, p.Z + 20) * CFrame.Angles(0, math.pi, 0),
							"TowTruck"
						)
						print("[DevTow] truck placed at", t.model:GetFullName(), p)
						return
					end
				end
				print("[DevTow] no free", want)
			elseif action == "hook" then
				if last then
					print("[DevTow] hook", TowService.tryHook(player, last))
				end
			elseif action == "unhook" then
				print("[DevTow] unhook", TowService.unhook(player))
			elseif action == "return" then
				TowService.returnSeconds = arg
				print("[DevTow] returnSeconds", arg)
			elseif action == "placebay" then
				local data = DataService.get(player)
				if data then
					data.inventory["machine_DismantleBay"] = 1
					-- Scan for a free spot so the test works on any saved yard layout.
					local PlotService = require(script.Parent.PlotService)
					local done = false
					for cz = 0, 14 do
						for cx = 0, 14 do
							if not done then
								local ok = PlotService.place(player, "DismantleBay", cx, cz, 0)
								if ok then
									done = true
									print("[DevTow] placebay true at", cx, cz)
								end
							end
						end
					end
					if not done then
						print("[DevTow] placebay false: no free spot")
					end
				end
			elseif action == "tobay" then
				local t = byPlayer[player]
				local tag = if typeof(arg) == "string" then arg else "DismantleBay"
				for _, bay in CollectionService:GetTagged(tag) do
					if t and bay:GetAttribute("OwnerUserId") == player.UserId then
						-- Truck stops short of the pad, rear toward it; the wreck trails behind the truck.
						local c = bay.Position + Vector3.new(0, 0, 19)
						VehicleService.teleport(
							player,
							CFrame.new(c.X, 2.5, c.Z) * CFrame.Angles(0, math.pi, 0)
						)
						local vehicle = VehicleService.get(player)
						if vehicle and vehicle.model.PrimaryPart then
							attachBehind(t, vehicle.model.PrimaryPart)
						end
						print("[DevTow] truck at bay")
					end
				end
			elseif action == "strip" then
				-- Moves the truck and player beside the bay wreck, then strips it with the live SalvageService.
				for _, t in tows do
					if t.state == "bay" and t.bayOwner == player and t.bay then
						local p = t.bay.Position
						-- A tow truck has no cargo bed, so strip from a pickup parked beside the bay.
						VehicleService.spawnPickup(
							player,
							CFrame.new(p.X + 14, 1.5, p.Z),
							"StarterPickup"
						)
						local ch = player.Character
						if ch then
							ch:PivotTo(CFrame.new(p.X + 8, 4, p.Z))
						end
						-- Publish the saved load to the HUD, as the garage spawn does; without this a full truck reads as empty.
						local CargoService = require(script.Parent.CargoService)
						CargoService.attachPrompts(player)
						task.wait(1.5)
						local data = DataService.get(player)
						local spawned = VehicleService.get(player)
						-- strip "empty": move the truck's load to the inventory first, so the haul has room.
						if arg == "empty" and data and spawned then
							for id, qty in spawned.cargo do
								data.inventory[id] = (data.inventory[id] or 0) + qty
								spawned.cargo[id] = nil
							end
							CargoService.refreshFor(player)
						end
						local function invWeight(): number
							local n = 0
							for _, qty in (if data then data.inventory else {}) do
								n += qty
							end
							return n
						end
						local veh = VehicleService.get(player)
						local function cargoQty(): number
							local n = 0
							for _, qty in (if veh then veh.cargo else {}) do
								n += qty
							end
							return n
						end
						local i0, c0 = invWeight(), cargoQty()
						local SalvageService = require(script.Parent.SalvageService)
						for i = 1, 6 do
							local ok = SalvageService.dismantleStep(player, t.model)
							print(
								"[DevTow] strip step",
								i,
								ok,
								"stage",
								t.model:GetAttribute("Stage")
							)
							if t.model:GetAttribute("Depleted") then
								break
							end
							task.wait(1)
						end
						print(
							"[DevTow] items inventory",
							i0,
							"->",
							invWeight(),
							"truck",
							c0,
							"->",
							cargoQty()
						)
						task.wait(1)
						print("[DevTow] bayStrips", data and data.stats.bayStrips or 0)
						print(
							"[DevTow] after strip state",
							t.state,
							"anchored",
							t.body.Anchored,
							t.body.Position
						)
					end
				end
			elseif action == "info" then
				local t = last
				if t then
					local veh = VehicleService.get(player)
					print(
						"[DevTow] state",
						t.state,
						"anchored",
						t.body.Anchored,
						"pos",
						t.body.Position,
						"hooked attr",
						t.model:GetAttribute("Hooked"),
						"bayOwner",
						t.model:GetAttribute("BayOwner"),
						"towLoad",
						veh and veh.model:GetAttribute("TowLoad"),
						"truck",
						veh and veh.model.PrimaryPart and veh.model.PrimaryPart.Position,
						"wreck",
						t.model:GetFullName()
					)
				end
			end
		end)
	end
end

return TowService
