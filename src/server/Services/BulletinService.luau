--!strict
-- BulletinService: a weekly rumour board beside the Contract Board. The board face always shows this week's two lines;
-- using its prompt (key H) pays "Rumor heard" $10 the first time per hint (discoveries hint_<id>, Ledger kind "rumor").
-- Built from a loop that waits for the Contract Board, so WorldService is untouched.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Hints = require(ReplicatedStorage.Shared.Config.Hints)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local BulletinService = {}

local weekOffset = 0 -- Studio only (DevHint)
local faceLabel: TextLabel? = nil

local function currentWeek(): number
	return Hints.week(os.time(), if RunService:IsStudio() then weekOffset else 0)
end

local function boardText(): string
	local lines = { "RUMOURS" }
	for _, hint in Hints.forWeek(currentWeek()) do
		table.insert(lines, "- " .. hint.text)
	end
	return table.concat(lines, "\n")
end

function BulletinService.refresh()
	if faceLabel then
		faceLabel.Text = boardText()
	end
end

-- Reads the board: pays once per hint. Returns the number of NEW hints paid.
function BulletinService.read(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 0
	end
	local paid = 0
	for _, hint in Hints.forWeek(currentWeek()) do
		local key = Hints.discoveryKey(hint.id)
		if not data.discoveries[key] then
			data.discoveries[key] = true -- before paying: never twice
			Ledger.source(player, "rumor", Hints.PAYOUT)
			paid += 1
		end
	end
	if paid > 0 then
		DataService.markDirty(player)
		NotifyService.send(player, string.format("Rumor heard. +$%d", paid * Hints.PAYOUT))
	else
		NotifyService.send(player, "You have heard these already. New rumours next week.")
	end
	return paid
end

local function build(anchor: Instance)
	local origin = anchor:GetPivot().Position
	local post = Instance.new("Part")
	post.Name = "BulletinBoard"
	post.Anchored = true
	post.Size = Vector3.new(9, 6, 0.6)
	post.Color = Color3.fromRGB(95, 70, 45)
	post.Material = Enum.Material.Wood
	post.Position = Vector3.new(origin.X + 14, 4.5, origin.Z)
	post.Parent = anchor.Parent

	local leg = Instance.new("Part")
	leg.Name = "BulletinLeg"
	leg.Anchored = true
	leg.Size = Vector3.new(1, 2, 1)
	leg.Color = post.Color
	leg.Material = Enum.Material.Wood
	leg.Position = Vector3.new(post.Position.X, 1, post.Position.Z)
	leg.Parent = post.Parent

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = post
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(235, 225, 190)
	label.TextColor3 = Color3.fromRGB(40, 30, 20)
	label.TextWrapped = true
	label.TextScaled = true
	label.Font = Enum.Font.Kalam
	label.Text = boardText()
	label.Parent = gui
	faceLabel = label

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Read the rumours"
	prompt.ObjectText = "Bulletin board"
	prompt.KeyboardKeyCode = Enum.KeyCode.H
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = post
	RateLimit.connectPrompt(prompt, "BulletinService.prompt", function(who: Player)
		BulletinService.read(who)
	end)
end

function BulletinService.start()
	if RunService:IsStudio() then
		-- Command-bar hook: DevHint:Fire(player, "week") moves one week on; "read" reads as that player.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevHint"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, what: string)
			if what == "week" then
				weekOffset += 1
				BulletinService.refresh()
			elseif what == "read" then
				print("[DevHint] paid", BulletinService.read(player))
			end
			print("[DevHint]", what, (faceLabel and faceLabel.Text or "no board"):gsub("\n", " | "))
		end)
	end
	task.spawn(function()
		for _ = 1, 60 do
			local anchor = Workspace:FindFirstChild("ContractBoard", true)
			if anchor then
				build(anchor)
				break
			end
			task.wait(1)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(600)
			BulletinService.refresh() -- the week can turn over mid-session
		end
	end)
end

return BulletinService
