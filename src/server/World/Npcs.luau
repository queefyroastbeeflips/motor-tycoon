--!strict
-- Npcs (map lane, docs/MAP_STORY.md): blocky people from parts. Each is one Model under Map.Props tagged "Npc" with
-- attributes NpcId and DisplayName, a name tag, a gentle idle sway, and a "Talk" ProximityPrompt. Until the build
-- lane's dialogue UI exists (QUESTIONS.md Q9) talking sends the next line from Config/Story as a notification, one
-- line per press, looping. All body parts are CanCollide and CanQuery off so people never block a road or a truck.
-- Placements below are the people that exist on the current map; more are added as their places are built.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Story = require(ReplicatedStorage.Shared.Config.Story)
local NotifyService = require(script.Parent.Parent.Services.NotifyService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Props = require(script.Parent.Props)

local Npcs = {}

export type Placement = {
	id: string,
	position: Vector3, -- feet on the ground, y = 0
	facing: Vector3, -- flat direction the NPC looks along
	shirt: Color3,
	pants: Color3,
	skin: Color3,
	hat: Color3?,
}

local SKIN = Color3.fromRGB(226, 184, 144)
local DARK_SKIN = Color3.fromRGB(150, 104, 76)

Npcs.placements = {
	{
		id = "Dave",
		position = Vector3.new(54, 0, -9),
		facing = Vector3.new(-1, 0, 0.4),
		shirt = Color3.fromRGB(70, 110, 160),
		pants = Color3.fromRGB(60, 60, 70),
		skin = SKIN,
		hat = Color3.fromRGB(180, 70, 50),
	},
	{
		id = "Pip",
		position = Vector3.new(120, 0, -8),
		facing = Vector3.new(-1, 0, 0),
		shirt = Color3.fromRGB(230, 170, 50),
		pants = Color3.fromRGB(70, 80, 120),
		skin = DARK_SKIN,
		hat = nil,
	},
	{
		id = "MayorDelphineCho",
		position = Vector3.new(170, 0, 114),
		facing = Vector3.new(0, 0, -1),
		shirt = Color3.fromRGB(120, 40, 80),
		pants = Color3.fromRGB(50, 50, 60),
		skin = DARK_SKIN,
		hat = nil,
	},
	{
		id = "NellTheNewsie",
		position = Vector3.new(142, 0, 82),
		facing = Vector3.new(1, 0, 0),
		shirt = Color3.fromRGB(220, 200, 90),
		pants = Color3.fromRGB(90, 70, 50),
		skin = SKIN,
		hat = Color3.fromRGB(60, 80, 120),
	},
	{
		id = "FlashFinnegan",
		position = Vector3.new(568, 0, -322),
		facing = Vector3.new(0, 0, 1),
		shirt = Color3.fromRGB(176, 52, 44),
		pants = Color3.fromRGB(40, 40, 50),
		skin = SKIN,
		hat = Color3.fromRGB(236, 234, 226),
	},
	{
		id = "CaptainReed",
		position = Vector3.new(-338, 0.6, 780),
		facing = Vector3.new(-1, 0, 0.2),
		shirt = Color3.fromRGB(40, 70, 110),
		pants = Color3.fromRGB(70, 60, 50),
		skin = SKIN,
		hat = Color3.fromRGB(30, 40, 70),
	},
} :: { Placement }

local swaying: { { model: Model, base: CFrame, phase: number } } = {}
local talkIndex: { [string]: { [number]: number } } = {} -- npcId -> userId -> next line

local function part(
	model: Model,
	name: string,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	base: CFrame
)
	return Props.part(
		model,
		name,
		size,
		base * offset,
		color,
		{ collide = false, query = false, shadow = false }
	)
end

local function nameTag(body: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromOffset(160, 26)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.MaxDistance = 40
	gui.AlwaysOnTop = false
	gui.Adornee = body
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextStrokeTransparency = 0.4
	label.Font = Enum.Font.GothamBold
	label.TextSize = 16
	label.Parent = gui
	gui.Parent = body
end

local function say(player: Player, npcId: string)
	local npc = Story.npcs[npcId]
	if not npc then
		return
	end
	local perPlayer = talkIndex[npcId]
	if not perPlayer then
		perPlayer = {}
		talkIndex[npcId] = perPlayer
	end
	local index = perPlayer[player.UserId] or 1
	NotifyService.send(player, npc.name .. ": " .. npc.lines[index])
	perPlayer[player.UserId] = if index >= #npc.lines then 1 else index + 1
end

function Npcs.buildOne(parent: Instance, placement: Placement): Model?
	local npc = Story.npcs[placement.id]
	if not npc then
		warn("[Npcs] no story entry for " .. placement.id)
		return nil
	end
	local model = Instance.new("Model")
	model.Name = "Npc_" .. placement.id
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model:SetAttribute("NpcId", placement.id)
	model:SetAttribute("DisplayName", npc.name)
	CollectionService:AddTag(model, "Npc")
	model.Parent = parent

	local flat = Vector3.new(placement.facing.X, 0, placement.facing.Z)
	local base = CFrame.lookAt(placement.position, placement.position + flat.Unit)
	-- Roblox looks along -Z, so the front of the body is at negative local Z.
	local legs =
		part(model, "Legs", Vector3.new(2, 2.4, 1), CFrame.new(0, 1.2, 0), placement.pants, base)
	local torso =
		part(model, "Torso", Vector3.new(2, 2.2, 1), CFrame.new(0, 3.5, 0), placement.shirt, base)
	part(
		model,
		"ArmLeft",
		Vector3.new(0.7, 2.2, 0.8),
		CFrame.new(-1.4, 3.5, 0),
		placement.shirt,
		base
	)
	part(
		model,
		"ArmRight",
		Vector3.new(0.7, 2.2, 0.8),
		CFrame.new(1.4, 3.5, 0),
		placement.shirt,
		base
	)
	local head =
		part(model, "Head", Vector3.new(1.4, 1.4, 1.4), CFrame.new(0, 5.3, 0), placement.skin, base)
	part(
		model,
		"EyeLeft",
		Vector3.new(0.2, 0.2, 0.1),
		CFrame.new(-0.3, 5.45, -0.72),
		Color3.fromRGB(30, 30, 30),
		base
	)
	part(
		model,
		"EyeRight",
		Vector3.new(0.2, 0.2, 0.1),
		CFrame.new(0.3, 5.45, -0.72),
		Color3.fromRGB(30, 30, 30),
		base
	)
	if placement.hat then
		part(model, "HatBrim", Vector3.new(2, 0.2, 2), CFrame.new(0, 6, 0), placement.hat, base)
		part(
			model,
			"HatTop",
			Vector3.new(1.4, 0.7, 1.4),
			CFrame.new(0, 6.4, 0),
			placement.hat,
			base
		)
	end
	model.PrimaryPart = torso
	nameTag(head, npc.name)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "TalkPrompt"
	prompt.ActionText = "Talk"
	prompt.ObjectText = npc.name
	prompt.MaxActivationDistance = 10
	prompt.HoldDuration = 0
	prompt.RequiresLineOfSight = false
	prompt.Parent = torso
	RateLimit.connectPrompt(prompt, "Npcs.talk", function(player: Player)
		say(player, placement.id)
	end)

	table.insert(swaying, { model = model, base = model:GetPivot(), phase = math.random() * 6 })
	_ = legs
	return model
end

local started = false

function Npcs.build(map: Instance)
	local props = map:FindFirstChild("Props")
	if not props then
		local made = Instance.new("Folder")
		made.Name = "Props"
		made.Parent = map
		props = made
	end
	for _, placement in Npcs.placements do
		local ok, err = pcall(Npcs.buildOne, props :: Instance, placement)
		if not ok then
			warn(string.format("[Npcs] %s failed: %s", placement.id, tostring(err)))
		end
	end
	if started then
		return
	end
	started = true
	-- One shared sway loop: only people with a player within 80 studs move, a tiny rock side to side.
	task.spawn(function()
		while true do
			task.wait(0.25)
			local roots: { Vector3 } = {}
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				if root and root:IsA("BasePart") then
					table.insert(roots, root.Position)
				end
			end
			local now = os.clock()
			for _, entry in swaying do
				if entry.model.Parent then
					local near = false
					for _, position in roots do
						if (position - entry.base.Position).Magnitude < 80 then
							near = true
							break
						end
					end
					if near then
						local angle = math.sin(now * 1.2 + entry.phase) * math.rad(4)
						entry.model:PivotTo(entry.base * CFrame.Angles(0, angle, 0))
					end
				end
			end
		end
	end)
end

return Npcs
