--!strict
-- TitleService: the over-head tag (name, tier, chosen title) and the Stats panel data.
-- The client only asks (TitleAction: "open" or "select" + title id); the server checks the title is earned, saves the
-- choice in data.unlocks (title_sel_<id>, one at a time) and rebuilds the BillboardGui, which replicates to everyone.
-- Billboards fade out beyond 60 studs. Stats and titles are read from saved data; nothing new is stored but the choice.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Titles = require(ReplicatedStorage.Shared.Config.Titles)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local TitleService = {}

local joinedAt: { [Player]: number } = {}

local function source(data: any): Titles.Source
	return { stats = data.stats, discoveries = data.discoveries, unlocks = data.unlocks }
end

local function tierOf(data: any): number
	return Tiers.of(data.unlocks)
end

local function label(
	parent: Instance,
	y: number,
	h: number,
	size: number,
	color: Color3,
	font: Enum.Font
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(0, y)
	l.Size = UDim2.fromScale(1, h)
	l.TextScaled = true
	l.TextSize = size
	l.Font = font
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.5
	l.Parent = parent
	return l
end

-- Rebuilds the tag on the player's head.
function TitleService.refreshTag(player: Player)
	local character = player.Character
	local head = character and character:FindFirstChild("Head")
	local data = DataService.get(player)
	if not character or not head or not head:IsA("BasePart") or not data then
		return
	end
	local old = head:FindFirstChild("TitleTag")
	if old then
		old:Destroy()
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- the tag carries the name
	end
	local title = Titles.byId(Titles.selected(source(data)))
	local gui = Instance.new("BillboardGui")
	gui.Name = "TitleTag"
	gui.Size = UDim2.fromOffset(200, 52)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = 60
	gui.AlwaysOnTop = false
	gui.Adornee = head
	local nameLabel = label(gui, 0, 0.5, 20, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	nameLabel.Text = player.DisplayName
	local sub = label(gui, 0.5, 0.4, 14, Color3.fromRGB(255, 220, 120), Enum.Font.GothamMedium)
	sub.Text = string.format("%s - Tier %d", if title then title.name else "Scrapper", tierOf(data))
	gui.Parent = head
end

function TitleService.state(player: Player): any?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local src = source(data)
	local list = {}
	for _, title in Titles.LIST do
		table.insert(
			list,
			{ id = title.id, name = title.name, how = title.how, earned = title.earned(src) }
		)
	end
	local stats: any = data.stats
	return {
		titles = list,
		selected = Titles.selected(src),
		earned = stats.totalEarned or 0,
		stripped = stats.salvageDismantled or 0,
		contracts = stats.contractsDone or 0,
		codex = Titles.codexEntries(src),
		bestStreak = (data.discoveries :: any)["daily_best"] or 0,
		bestLap = (data.discoveries :: any)["best_lap_SpeedwayLap"], -- personal bests (bible 22.11)
		bestJump = (data.discoveries :: any)["best_jump"],
		bestSale = (data.discoveries :: any)["best_sale"],
		tier = tierOf(data),
		session = math.floor(os.clock() - (joinedAt[player] or os.clock())),
	}
end

function TitleService.push(player: Player, open: boolean?)
	local state = TitleService.state(player)
	if state then
		state.open = open
		Remotes.get("TitleState"):FireClient(player, state)
	end
end

function TitleService.select(player: Player, id: unknown): (boolean, string)
	local title = if typeof(id) == "string" then Titles.byId(id) else nil
	local data = DataService.get(player)
	if not title or not data then
		return false, "Unknown title."
	end
	if not title.earned(source(data)) then
		return false, "Not earned yet: " .. title.how
	end
	for _, other in Titles.LIST do
		data.unlocks[Titles.selKey(other.id)] = nil
	end
	data.unlocks[Titles.selKey(title.id)] = true
	DataService.markDirty(player)
	TitleService.refreshTag(player)
	return true, "Title: " .. title.name
end

function TitleService.start()
	if game:GetService("RunService"):IsStudio() then
		-- Command-bar hook: DevTitle:Fire(player, "grant") pretends 150 wrecks stripped and a 7-day streak.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevTitle"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, what: string)
			local data = DataService.get(player)
			if data and what == "grant" then
				data.stats.salvageDismantled = 150
				(data.discoveries :: any)["daily_best"] = 7
				print("[DevTitle] granted")
			end
			TitleService.refreshTag(player)
		end)
	end
	local action = Remotes.get("TitleAction")
	action.OnServerEvent:Connect(function(player: Player, kind: unknown, id: unknown)
		if not RateLimit.allow(player, "TitleAction") then
			return
		end
		if kind == "select" then
			local _, message = TitleService.select(player, id)
			NotifyService.send(player, message)
		elseif kind ~= "open" then
			return
		end
		TitleService.push(player, true)
	end)

	local function onJoin(player: Player)
		joinedAt[player] = os.clock()
		player.CharacterAdded:Connect(function()
			-- Wait for the profile, then for the head to exist.
			task.spawn(function()
				local waited = 0
				while player.Parent and not DataService.get(player) and waited < 30 do
					waited += 1
					task.wait(1)
				end
				task.wait(0.5)
				TitleService.refreshTag(player)
			end)
		end)
		task.delay(5, function()
			if player.Parent then
				TitleService.refreshTag(player)
				TitleService.push(player, false)
			end
		end)
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		onJoin(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		joinedAt[player] = nil
	end)
	-- Titles are earned during play: refresh every minute so a new one shows without a rejoin.
	task.spawn(function()
		while true do
			task.wait(60)
			for _, player in Players:GetPlayers() do
				TitleService.refreshTag(player)
			end
		end
	end)
end

return TitleService
