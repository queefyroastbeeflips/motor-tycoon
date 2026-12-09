--!strict
-- BarnService: one hidden barn per server (random of 3 spots) with a ruined classic chassis inside.
-- Discovery pays once per player. Restoration is per player in 3 stages paid from inventory; a finished
-- classic is sold or displayed in the yard, once per 24h. Spec: docs/PLANNER.md item 4.
-- Progress lives in data.discoveries: barn_found, classic_stage_1..3, classic_displayed.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Barn = require(ReplicatedStorage.Shared.Config.Barn)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local TruckStock = require(script.Parent.TruckStock)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)
local ProgressionService = require(script.Parent.ProgressionService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local BarnService = {}

local spot: Vector3? = nil

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = position
	p.Color = color
	p.Material = material
	p.Parent = parent
	return p
end

local function stagesDone(data: any): number
	local n = 0
	for i = 1, #Barn.STAGES do
		if data.discoveries["classic_stage_" .. i] then
			n = i
		end
	end
	return n
end

local function describeStage(index: number): string
	local parts = {}
	for materialId, qty in Barn.STAGES[index] do
		local def = Materials[materialId]
		table.insert(
			parts,
			string.format("%d %s", qty, if def then def.displayName else materialId)
		)
	end
	table.sort(parts)
	return table.concat(parts, " + ")
end

local function onCooldown(data: any): number
	local at = data.stats.classicAt
	if typeof(at) == "number" then
		return math.max(0, at + Barn.COOLDOWN_SECONDS - os.time())
	end
	return 0
end

-- One restoration step from the chassis prompt (hold E).
function BarnService.restore(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local wait = onCooldown(data)
	if wait > 0 then
		NotifyService.send(
			player,
			string.format(
				"You finished a classic recently. Come back in %d min.",
				math.ceil(wait / 60)
			)
		)
		return
	end
	local done = stagesDone(data)
	if done >= #Barn.STAGES then
		NotifyService.send(player, "Restoration complete! Choose Sell (F) or Display (G).")
		return
	end
	local stage = done + 1
	for materialId, qty in Barn.STAGES[stage] do
		if TruckStock.count(player, data, materialId) < qty then
			NotifyService.send(
				player,
				string.format("Stage %d needs %s.", stage, describeStage(stage))
			)
			return
		end
	end
	for materialId, qty in Barn.STAGES[stage] do
		TruckStock.take(player, data, materialId, qty)
	end
	data.discoveries["classic_stage_" .. stage] = true
	DataService.markDirty(player)
	if stage >= #Barn.STAGES then
		NotifyService.send(player, "Restoration complete! Choose Sell (F) or Display (G).")
	else
		NotifyService.send(
			player,
			string.format("Stage %d done. Next: %s.", stage, describeStage(stage + 1))
		)
	end
end

-- Shared by sell and display: needs all stages done and no cooldown. Resets the stages.
local function finish(player: Player): any?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	if onCooldown(data) > 0 or stagesDone(data) < #Barn.STAGES then
		NotifyService.send(player, "Restore all three stages first.")
		return nil
	end
	for i = 1, #Barn.STAGES do
		data.discoveries["classic_stage_" .. i] = nil
	end
	data.stats.classicAt = os.time()
	DataService.markDirty(player)
	return data
end

function BarnService.sell(player: Player)
	local data = finish(player)
	if not data then
		return
	end
	Ledger.source(player, "barn", Barn.SELL_PRICE)
	data.stats.totalEarned += Barn.SELL_PRICE
	DataService.markDirty(player)
	NotifyService.send(player, string.format("Classic sold! +$%d", Barn.SELL_PRICE))
	ProgressionService.check(player)
end

function BarnService.display(player: Player)
	local data = finish(player)
	if not data then
		return
	end
	data.discoveries["classic_displayed"] = true
	DataService.markDirty(player)
	PlotService.refreshDisplay(player)
	NotifyService.send(player, "Your restored classic is on display in your yard!")
end

local function buildBarn(position: Vector3)
	local folder = Instance.new("Folder")
	folder.Name = "HiddenBarn"
	folder.Parent = Workspace
	local wood = Color3.fromRGB(88, 56, 40)
	-- Walls (front, facing +Z, stays open) and roof.
	part(
		folder,
		"BackWall",
		Vector3.new(26, 14, 1),
		position + Vector3.new(0, 7, -9),
		wood,
		Enum.Material.Wood
	)
	part(
		folder,
		"LeftWall",
		Vector3.new(1, 14, 18),
		position + Vector3.new(-13, 7, 0),
		wood,
		Enum.Material.Wood
	)
	part(
		folder,
		"RightWall",
		Vector3.new(1, 14, 18),
		position + Vector3.new(13, 7, 0),
		wood,
		Enum.Material.Wood
	)
	part(
		folder,
		"Roof",
		Vector3.new(28, 1, 20),
		position + Vector3.new(0, 14.5, 0),
		Color3.fromRGB(70, 48, 36),
		Enum.Material.Wood
	)

	-- Ruined classic chassis inside.
	local chassis = part(
		folder,
		"ClassicChassis",
		Vector3.new(6, 1.6, 12),
		position + Vector3.new(0, 2.2, 0),
		Color3.fromRGB(120, 78, 50),
		Enum.Material.CorrodedMetal
	)
	part(
		folder,
		"Cab",
		Vector3.new(5, 2.4, 5),
		position + Vector3.new(0, 4.2, -1),
		Color3.fromRGB(105, 70, 48),
		Enum.Material.CorrodedMetal
	)
	for _, offset in
		{
			Vector3.new(-3.4, 1.5, -4),
			Vector3.new(3.4, 1.5, -4),
			Vector3.new(-3.4, 1.5, 4),
			Vector3.new(3.4, 1.5, 4),
		}
	do
		local wheel = part(
			folder,
			"Wheel",
			Vector3.new(1.2, 3, 3),
			position + offset,
			Color3.fromRGB(35, 35, 38),
			Enum.Material.Rubber
		)
		wheel.Shape = Enum.PartType.Cylinder
	end

	local specs = {
		{
			name = "RestorePrompt",
			action = "Restore classic",
			key = Enum.KeyCode.E,
			hold = 1.2,
			offset = 0,
			fn = BarnService.restore,
		},
		{
			name = "SellPrompt",
			action = "Sell classic",
			key = Enum.KeyCode.F,
			hold = 0.6,
			offset = 70,
			fn = BarnService.sell,
		},
		{
			name = "DisplayPrompt",
			action = "Display in my yard",
			key = Enum.KeyCode.G,
			hold = 0.6,
			offset = 140,
			fn = BarnService.display,
		},
	}
	for _, spec in specs do
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = spec.name
		prompt.ActionText = spec.action
		prompt.ObjectText = "Rusty classic"
		prompt.KeyboardKeyCode = spec.key
		prompt.HoldDuration = spec.hold
		prompt.UIOffset = Vector2.new(0, spec.offset)
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = chassis
		RateLimit.connectPrompt(prompt, "BarnService." .. spec.name, spec.fn)
	end
end

-- Studio dev hook helper: clears all barn progress for the player.
function BarnService.devReset(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	data.discoveries["barn_found"] = nil
	data.discoveries["classic_displayed"] = nil
	for i = 1, #Barn.STAGES do
		data.discoveries["classic_stage_" .. i] = nil
	end
	data.stats.classicAt = nil
	PlotService.refreshDisplay(player)
	DataService.markDirty(player)
end

function BarnService.getSpot(): Vector3?
	return spot
end

function BarnService.start()
	spot = Barn.SPOTS[math.random(1, #Barn.SPOTS)]
	buildBarn(spot :: Vector3)

	-- Discovery: first time a player gets within range pays once, saved in discoveries.barn_found.
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local data = DataService.get(player)
				local root = player.Character
					and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if data and root and not data.discoveries["barn_found"] then
					local flat = Vector3.new(
						root.Position.X - (spot :: Vector3).X,
						0,
						root.Position.Z - (spot :: Vector3).Z
					)
					if flat.Magnitude <= Barn.DISCOVER_RADIUS then
						data.discoveries["barn_found"] = true
						BadgeAwardService.award(player, "barn_finder")
						Ledger.source(player, "barn", Barn.DISCOVERY_REWARD)
						DataService.markDirty(player)
						NotifyService.send(
							player,
							string.format("You found a hidden barn! +$%d", Barn.DISCOVERY_REWARD)
						)
					end
				end
			end
		end
	end)
end

return BarnService
