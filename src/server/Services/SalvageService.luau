--!strict
-- SalvageService: server tracks per-object stage and pays out rewards.
-- Salvage objects are Models in workspace tagged "Salvage" with a string attribute SalvageType.
-- Clients only request "dismantle step on object"; server validates distance and stage.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local SalvageObjects = require(game.ReplicatedStorage.Shared.Config.SalvageObjects)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local CargoService = require(script.Parent.CargoService)
local JobService = require(script.Parent.JobService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PartRollService = require(script.Parent.PartRollService)
local PartWorldService = require(script.Parent.PartWorldService)
local CodexService = require(script.Parent.CodexService)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local EventParticipation = require(script.Parent.EventParticipation)
local Flags = require(script.Parent.Parent.Flags)

local Mutations = require(game.ReplicatedStorage.Shared.Config.Mutations)
local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)

local NotifyService = require(script.Parent.NotifyService)
local ScrapRushService = require(script.Parent.ScrapRushService)
local WeatherService = require(script.Parent.WeatherService)

local Sinister = require(game.ReplicatedStorage.Shared.Config.Sinister)

local MAX_INTERACT_DISTANCE = 12

local stageByObject: { [Instance]: number } = {}
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local ToolLadder = require(game.ReplicatedStorage.Shared.Config.ToolLadder)
local Badges = require(game.ReplicatedStorage.Shared.Config.Badges)
local Combo = require(game.ReplicatedStorage.Shared.Config.Combo)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local RegionEconomy = require(game.ReplicatedStorage.Shared.Config.RegionEconomy)
local Regions = require(game.ReplicatedStorage.Shared.Config.Regions)
local Dustbowl = require(game.ReplicatedStorage.Shared.Config.Dustbowl)
local Tiers = require(game.ReplicatedStorage.Shared.Config.Tiers)
local WreckClassService = require(script.Parent.WreckClassService)
local BarnKeyService = require(script.Parent.BarnKeyService)

local SalvageService = {}

-- Loot claim (planner Q22): the first stripper owns a wreck for CLAIM_SECONDS, refreshed by each of their steps, so
-- nobody else can wait and take the paying last step. The stage count stays when a claim ends.
SalvageService.CLAIM_SECONDS = 30
-- V2-6: how long a stripped shell stays reserved for whoever stripped it (time to fetch the Tow Truck).
SalvageService.SHELL_CLAIM_SECONDS = 120
-- Wreck types that leave a shell the Car Crusher takes. Event wrecks cannot be towed, so they leave none.
local SHELL_TYPES = { CarWreck = true, PileupWreck = true, NightWreck = true }
local SHARED_TYPES = { MetalCrate = true, SpillCrate = true } -- crates stay first come, first served
local claims: { [Instance]: { userId: number, at: number } } = {}

function SalvageService.claimedByOther(player: Player, object: Instance): boolean
	local claim = claims[object]
	if not claim or claim.userId == player.UserId then
		return false
	end
	if os.clock() - claim.at >= SalvageService.CLAIM_SECONDS then
		claims[object] = nil
		return false
	end
	return true
end

-- The same strip combo the client draws (Config/Combo), kept here only for the Combo King badge.
local combos: { [Player]: { count: number, at: number } } = {}

local function countCombo(player: Player)
	local now = os.clock()
	local c = combos[player]
	local count = Combo.nextCount(if c then c.count else 0, if c then c.at else nil, now)
	combos[player] = { count = count, at = now }
	if count >= Combo.CAP then
		BadgeAwardService.award(player, "combo_king")
	end
end

Players.PlayerRemoving:Connect(function(player: Player)
	combos[player] = nil
	for object, claim in claims do
		if claim.userId == player.UserId then
			claims[object] = nil
		end
	end
end)

-- Studio-only: DevCodex sets this to force one rare material into the next final-step roll.
SalvageService.devForceRare = nil :: string?

-- Studio-only: DevMutation sets this to force a mutation id on the next rolled object.
SalvageService.devForceMutation = nil :: string?

-- Roll (or clear) the visible mutation on a salvage model. Stores attribute Mutation (Codex id) and
-- re-skins the Body part. Call at spawn and at every respawn.
function SalvageService.applyMutation(model: Model, forceId: string?)
	local kind = model:GetAttribute("SalvageType")
	if
		kind == "NightWreck"
		or kind == "StormWreck"
		or kind == "GhostWreck"
		or kind == "RadioWreck"
	then
		return -- conditional wrecks keep their own look
	end
	local forced = forceId or SalvageService.devForceMutation
	SalvageService.devForceMutation = nil
	local mutation = if forced
		then Mutations.byId(forced)
		elseif Mutations.rollRareWreck(kind, math.random()) then Mutations.byId(
			Mutations.RARE_WRECK_ID
		)
		else Mutations.roll(
			math.random(),
			ScrapRushService.mutationMultiplier(),
			WeatherService.get()
		)
	local body = model:FindFirstChild("Body") :: BasePart?
	local old = model:FindFirstChild("MutationTrim")
	if old then
		old:Destroy()
	end
	local oldDrip = body and body:FindFirstChild("MutationDrip")
	if oldDrip then
		oldDrip:Destroy()
	end
	local oldGlint = body and body:FindFirstChild("MutationGlint")
	if oldGlint then
		oldGlint:Destroy()
	end
	local gui = body and body:FindFirstChildOfClass("BillboardGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	local typeId = model:GetAttribute("SalvageType")
	local def = if typeof(typeId) == "string" then SalvageObjects[typeId] else nil
	local wreckName = model:GetAttribute("WreckName")
	local name = if typeof(wreckName) == "string"
		then wreckName
		elseif def then def.displayName
		else ""
	-- Remember the plain look once, so a respawn without a mutation goes back to it.
	if body and body:GetAttribute("BaseColor") == nil then
		body:SetAttribute("BaseColor", body.Color)
		body:SetAttribute("BaseMaterial", body.Material.Name)
	end
	if not mutation then
		model:SetAttribute("Mutation", nil)
		if body then
			local c = body:GetAttribute("BaseColor")
			local m = body:GetAttribute("BaseMaterial")
			if typeof(c) == "Color3" then
				body.Color = c
			end
			if typeof(m) == "string" then
				body.Material = (Enum.Material :: any)[m]
			end
		end
		if label and def then
			label.Text = name
		end
		return
	end
	model:SetAttribute("Mutation", mutation.id)
	if body then
		body.Color = mutation.color
		body.Material = mutation.material
		if mutation.drip then
			local drip = Instance.new("ParticleEmitter")
			drip.Name = "MutationDrip"
			drip.Color = ColorSequence.new(Color3.fromRGB(120, 170, 220))
			drip.Size = NumberSequence.new(0.15)
			drip.Lifetime = NumberRange.new(0.6, 0.9)
			drip.Rate = 6
			drip.Speed = NumberRange.new(0)
			drip.Acceleration = Vector3.new(0, -20, 0)
			drip.Transparency = NumberSequence.new(0.3)
			drip.Parent = body
		end
		if mutation.glint then
			local glint = Instance.new("ParticleEmitter")
			glint.Name = "MutationGlint"
			glint.Color = ColorSequence.new(Color3.fromRGB(255, 220, 110))
			glint.LightEmission = 1
			glint.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.6),
				NumberSequenceKeypoint.new(1, 0),
			})
			glint.Lifetime = NumberRange.new(0.8, 1.4)
			glint.Rate = 8
			glint.Speed = NumberRange.new(1, 3)
			glint.SpreadAngle = Vector2.new(180, 180)
			glint.Parent = body
		end
		if mutation.neon then
			local trim = Instance.new("Part")
			trim.Name = "MutationTrim"
			trim.Anchored = true
			trim.CanCollide = false
			trim.Material = Enum.Material.Neon
			trim.Color = mutation.trimColor or Color3.fromRGB(255, 240, 120)
			trim.Size = Vector3.new(body.Size.X + 0.2, 0.4, body.Size.Z + 0.2)
			trim.CFrame = body.CFrame * CFrame.new(0, body.Size.Y / 2 - 0.2, 0)
			trim.Parent = model
		end
	end
	if label and def then
		label.Text = string.format("%s %s x%.1f", mutation.displayName, name, mutation.multiplier)
	end
end

local function rollRewards(
	def: SalvageObjects.SalvageDef,
	mutationId: unknown?
): { [string]: number }
	local out = {}
	for _, r in def.rewards do
		out[r.material] = math.random(r.min, r.max)
	end
	if typeof(mutationId) == "string" then
		Mutations.scale(out, Mutations.byId(mutationId), function(id)
			local m = Materials[id]
			return m ~= nil and m.rare == true
		end)
	end
	-- A rare wreck always gives one rare part (GAME_BIBLE 23.4).
	local mutation = if typeof(mutationId) == "string" then Mutations.byId(mutationId) else nil
	if mutation and mutation.guaranteedRare then
		local pick = Mutations.RARE_PARTS[math.random(1, #Mutations.RARE_PARTS)]
		out[pick] = (out[pick] or 0) + 1
	end
	-- Rare finds: independent chance per entry, one unit each.
	if def.rareChances then
		for _, rare in def.rareChances do
			if math.random() < rare.chance * ScrapRushService.rareMultiplier() then
				out[rare.material] = (out[rare.material] or 0) + 1
			end
		end
	end
	if SalvageService.devForceRare then
		out[SalvageService.devForceRare] = (out[SalvageService.devForceRare] or 0) + 1
		SalvageService.devForceRare = nil
	end
	return out
end

-- Sinister payout (planner Q4): $1500 the first time ever, then $300, at most Sinister.DAILY_CAP paid
-- finds per profile per UTC day. Returns the amount paid.
function SalvageService.paySinister(player: Player, now: number?): number
	local data = DataService.get(player)
	if not data then
		return 0
	end
	local firstEver = CodexService.discover(player, "sinister")
	local day = Sinister.day(now or os.time())
	local paid = Sinister.paidToday(data.discoveries, day)
	local amount = Sinister.payout(firstEver, paid)
	if amount <= 0 then
		NotifyService.send(player, "Sinister find (daily limit)")
		return 0
	end
	-- Drop old days' keys so they do not pile up, then record today's paid find.
	local prefix = "sinister_paid_"
	local today = string.format("%s%d_", prefix, day)
	for key in data.discoveries do
		if string.sub(key, 1, #prefix) == prefix and string.sub(key, 1, #today) ~= today then
			data.discoveries[key] = nil
		end
	end
	data.discoveries[Sinister.key(day, paid + 1)] = true
	Ledger.source(player, "sinister", amount)
	DataService.markDirty(player)
	NotifyService.send(player, string.format("Sinister find! +$%d", amount))
	return amount
end

-- Dismantle Bay bonus (W2): +25% on every non-rare quantity, rounded randomly so the average is exact.
function SalvageService.bayScale(rewards: { [string]: number })
	for id, qty in rewards do
		local m = Materials[id]
		if not (m and m.rare == true) then
			rewards[id] = math.floor(qty * 1.25 + math.random())
		end
	end
end

-- Common materials only; rare finds are never scaled.
function SalvageService.scaleCommon(rewards: { [string]: number }, factor: number)
	for id, qty in rewards do
		local m = Materials[id]
		if not (m and m.rare == true) then
			rewards[id] = math.floor(qty * factor + math.random())
		end
	end
end

-- The region an object belongs to for pay: where it spawned (SpawnRegion, set by WorldService), else where it is now.
function SalvageService.regionOf(object: Model): string
	local spawned = object:GetAttribute("SpawnRegion")
	if typeof(spawned) == "string" then
		return spawned
	end
	local position = object:GetPivot().Position
	local region = Regions.at(position.X, position.Z)
	return if region then region.id else "Wilderness"
end

function SalvageService.dismantleStep(player: Player, object: Instance): boolean
	if not CollectionService:HasTag(object, "Salvage") or not object:IsA("Model") then
		return false
	end
	-- A wreck on a tow rope cannot be stripped, and a wreck in someone's bay belongs to that player.
	if object:GetAttribute("Hooked") == true then
		return false
	end
	local bayOwner = object:GetAttribute("BayOwner")
	if typeof(bayOwner) == "number" and bayOwner ~= player.UserId then
		return false
	end
	local typeId = object:GetAttribute("SalvageType")
	local def = if typeof(typeId) == "string" then SalvageObjects[typeId] else nil
	if not def then
		return false
	end

	-- A depleted object gives nothing until it respawns (otherwise extra steps would re-roll the loot).
	if object:GetAttribute("Depleted") == true then
		return false
	end

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not root
		or (root.Position - object:GetPivot().Position).Magnitude > MAX_INTERACT_DISTANCE
	then
		return false
	end

	if SalvageService.claimedByOther(player, object) then
		NotifyService.send(player, "Someone is working on this.")
		return false
	end

	-- Cutting Torch owners need one step fewer (minimum 2) on wrecks and appliances. Checked here
	-- on the server from saved ownership, so no client request can fake it.
	local steps = WreckClassService.stages(object) or def.stages
	local needed = steps
	local profile = DataService.get(player)
	local tool = if profile then ToolLadder.best(profile.unlocks) else ToolLadder.best({})
	if
		tool.stepsOff > 0
		and (
			typeId == "CarWreck"
			or typeId == "PileupWreck"
			or typeId == "NightWreck"
			or typeId == "Appliance"
		)
	then
		needed = ToolLadder.steps(tool, steps)
	end
	-- C116 (flag dustbowl): tier gate for the ghost town, checked here on the server from saved unlocks.
	if Flags.enabled("dustbowl") then
		local regionId = SalvageService.regionOf(object :: Model)
		if
			not Dustbowl.regionAllows(regionId, Tiers.of(if profile then profile.unlocks else {}))
		then
			NotifyService.send(player, Dustbowl.SIGN)
			return false
		end
	end
	local stage = (stageByObject[object] or 0) + 1
	local toCargo = false
	local lootTally: { [string]: number }? = nil
	if stage >= needed then
		local mutationId = object:GetAttribute("Mutation")
		local rewards = rollRewards(def, mutationId)
		if typeof(bayOwner) == "number" then
			SalvageService.bayScale(rewards)
		end
		-- Region richness and region materials (ECONOMY_CHECK E3, flag regionRichness); the tool yield counts on every
		-- wreck type (E1). With the flag off this is the old rule: yield on Car, Pileup and Night wrecks only.
		if Flags.enabled("regionRichness") then
			local regionId = SalvageService.regionOf(object :: Model)
			RegionEconomy.addExtras(regionId, typeId :: string, rewards, math.random)
			local factor = RegionEconomy.factor(regionId, typeId :: string, tool.yield)
			if factor ~= 1 then
				SalvageService.scaleCommon(rewards, factor)
			end
		elseif
			tool.yield > 1
			and (typeId == "CarWreck" or typeId == "PileupWreck" or typeId == "NightWreck")
		then
			SalvageService.scaleCommon(rewards, tool.yield)
		end
		-- C116 (flag dustbowl): 15 percent of Dustbowl wrecks are Sun-Baked, common pay x1.3.
		if
			Flags.enabled("dustbowl")
			and RegionEconomy.WRECKS[typeId :: string]
			and SalvageService.regionOf(object :: Model) == "Dustbowl"
			and Dustbowl.sunBaked(math.random())
		then
			SalvageService.scaleCommon(rewards, Dustbowl.value(100, true) / 100)
			NotifyService.send(player, "Sun-Baked! Worth more.")
		end
		local parts = PartRollService.roll(player, object, typeId :: string)
		if parts then
			PartRollService.scale(rewards, parts.factor)
		end
		-- With physical parts on, the parts are the pay: common materials are not paid, rare finds still are.
		local asParts = parts ~= nil and PartWorldService.active()
		if parts and asParts then
			if not PartWorldService.hasRoom(player, #parts.rolls) then
				NotifyService.send(player, "Sell or load your loose parts first.")
				return false
			end
			for id in rewards do
				local material = Materials[id]
				if not (material and material.rare == true) then
					rewards[id] = nil
				end
			end
		end
		lootTally = rewards
		-- All or nothing: if the loot cannot be carried or loaded, the last step does not happen.
		if not asParts or next(rewards) ~= nil then
			local placed, loadedIntoTruck = CargoService.placeRewards(player, rewards)
			if not placed then
				return false
			end
			toCargo = loadedIntoTruck
		end
		if parts then
			PartRollService.commit(player, object, parts)
			if asParts then
				local mutation = if typeof(mutationId) == "string"
					then Mutations.byId(mutationId)
					else nil
				local bonus = (if mutation then mutation.multiplier else 1)
					* (if typeof(bayOwner) == "number" then 1.25 else 1)
				PartWorldService.spawnFor(player, parts.rolls, object:GetPivot().Position, bonus)
			end
		end
		-- Codex: first time each material or salvage type is obtained.
		for materialId in rewards do
			CodexService.discover(player, materialId)
		end
		CodexService.discover(player, def.id)
		require(script.Parent.WreckStoryService).reveal(player, def.id) -- lazy require, C74
		if typeof(mutationId) == "string" then
			CodexService.discover(player, mutationId)
		end
		ScrapRushService.claim(player)
		BarnKeyService.onStrip(player, typeId :: string)
		-- Sinister grade (Night/Storm wreck, 1 in 100): Codex entry plus a big one-time payout.
		if object:GetAttribute("Sinister") == true then
			SalvageService.paySinister(player)
		end
	end
	-- Event wrecks and crates are shared; everything else is claimed by an accepted step.
	if object:GetAttribute("EventId") == nil and not SHARED_TYPES[typeId :: string] then
		claims[object] = { userId = player.UserId, at = os.clock() }
	end
	stageByObject[object] = stage
	-- A wreck removed before it respawns (Night Wreck at dawn, event end) must not stay in these tables.
	if not watched[object] then
		watched[object] = true
		object.Destroying:Connect(function()
			stageByObject[object] = nil
			claims[object] = nil
		end)
	end
	object:SetAttribute("Stage", stage) -- clients read this to show visual damage
	countCombo(player)
	-- Feedback for the acting player only (sound, particles, toast); one remote per accepted step.
	Remotes.get("DismantleStep"):FireClient(player, {
		object = object,
		stage = math.min(stage, needed),
		total = needed,
		loot = lootTally,
	})

	if stage >= needed then
		local data = DataService.get(player)
		if data then
			data.stats.salvageDismantled += 1
			if bayOwner == player.UserId then
				data.stats.bayStrips = (data.stats.bayStrips or 0) + 1
			end
		end
		ObjectiveService.report(player, "salvage")
		JobService.note(player, "strip", if typeof(typeId) == "string" then typeId else nil, 1)
		local wreckBadge = Badges.WRECK[typeId :: string]
		if wreckBadge then
			BadgeAwardService.award(player, wreckBadge)
		end
		if ScrapRushService.isActive() then
			BadgeAwardService.award(player, "rush_hour")
		end
		if data and data.stats.salvageDismantled >= 3 then
			ObjectiveService.report(player, "strip_more")
		end
		if tool.id ~= "" then
			ObjectiveService.report(player, "use_torch")
		end
		Ledger.funnel(player, 2)
		local eventId = object:GetAttribute("EventId")
		if typeof(eventId) == "string" then
			EventParticipation.record(eventId, player)
		end
		if toCargo and (typeId == "CarWreck" or typeId == "PileupWreck") then
			ObjectiveService.report(player, "haul")
		end
		claims[object] = nil
		if
			SHELL_TYPES[typeId :: string]
			and PartWorldService.active()
			and Flags.enabled("towing")
			and eventId == nil
			and object:GetAttribute("Sinister") ~= true
		then
			-- The claim runs out CLAIM_SECONDS after `at`, so date it forward to last SHELL_CLAIM_SECONDS.
			local extra = SalvageService.SHELL_CLAIM_SECONDS - SalvageService.CLAIM_SECONDS
			claims[object] = { userId = player.UserId, at = os.clock() + extra }
			object:SetAttribute("Shell", true) -- before Depleted: listeners read both
		end
		object:SetAttribute("Depleted", true)
		local function respawn()
			-- A shell away from its spot (on a rope or a crusher) must not turn back into a whole wreck there.
			-- A wreck that was removed meanwhile (dawn takes the Night Wreck) stays Away for ever: stop waiting on it.
			if object.Parent and object:GetAttribute("Away") == true then
				task.delay(5, respawn)
				return
			end
			stageByObject[object] = nil
			claims[object] = nil
			PartRollService.forget(object)
			object:SetAttribute("Shell", nil)
			object:SetAttribute("Stage", 0)
			object:SetAttribute("Depleted", false)
			WreckClassService.reroll(object)
			SalvageService.applyMutation(object :: Model)
		end
		task.delay(def.respawnSeconds, respawn)
	end
	return true
end

return SalvageService
