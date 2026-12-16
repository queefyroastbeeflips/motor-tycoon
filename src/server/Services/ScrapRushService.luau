--!strict
-- ScrapRushService: the weekly Scrap Rush window (Config/ScrapRush). Publishes Workspace attributes
-- ScrapRush (bool) and ScrapRushEndsAt, boosts rare and mutation odds while active, and gives the Rush
-- Orange paint once to anyone who strips a wreck during it. Spec: docs/PLANNER.md item L.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local ScrapRush = require(game.ReplicatedStorage.Shared.Config.ScrapRush)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)

local ScrapRushService = {}

-- Studio-only override: epoch second when a forced rush ends (nil = follow the real calendar).
local devEndsAt: number? = nil

local lastStrip: { [Player]: number } = {}

local function endsAt(): number?
	local now = os.time()
	if devEndsAt then
		if now < devEndsAt then
			return devEndsAt
		end
		devEndsAt = nil
	end
	if ScrapRush.isActive(now) then
		return ScrapRush.endsAt(now)
	end
	return nil
end

function ScrapRushService.isActive(): boolean
	return endsAt() ~= nil
end

function ScrapRushService.rareMultiplier(): number
	return if ScrapRushService.isActive() then ScrapRush.RARE_MULT else 1
end

function ScrapRushService.mutationMultiplier(): number
	return if ScrapRushService.isActive() then ScrapRush.MUTATION_MULT else 1
end

-- Called on a final dismantle step. Gives the one-time cosmetic reward during an active rush.
function ScrapRushService.claim(player: Player): boolean
	if not ScrapRushService.isActive() then
		return false
	end
	local data = DataService.get(player)
	if not data or data.discoveries[ScrapRush.REWARD_KEY] then
		return false
	end
	local now = os.time()
	if not ScrapRush.stripCounts(lastStrip[player], now) then
		return false
	end
	lastStrip[player] = now
	data.discoveries[ScrapRush.REWARD_KEY] = true
	DataService.markDirty(player)
	NotifyService.send(player, "Scrap Rush reward: Rush Orange truck paint unlocked!")
	return true
end

local warned = 0

local function publish()
	local e = endsAt()
	-- C105: one heads-up per slot, 10 minutes ahead; attribute lets the UI show a countdown.
	local soon = ScrapRush.isWarning(os.time())
	Workspace:SetAttribute("ScrapRushSoon", soon)
	if soon and warned ~= ScrapRush.nextStart(os.time()) then
		warned = ScrapRush.nextStart(os.time())
		for _, p in Players:GetPlayers() do
			NotifyService.send(p, "Scrap Rush starts in 10 minutes. Get your truck ready!")
		end
	end
	local was = Workspace:GetAttribute("ScrapRush") == true
	Workspace:SetAttribute("ScrapRush", e ~= nil)
	Workspace:SetAttribute("ScrapRushEndsAt", e or 0)
	if e and not was then
		for _, p in Players:GetPlayers() do
			NotifyService.send(p, "SCRAP RUSH! Rare finds x3 and more mutations for a short while.")
		end
	elseif was and not e then
		for _, p in Players:GetPlayers() do
			NotifyService.send(p, "Scrap Rush is over. See you next Saturday.")
		end
	end
end

function ScrapRushService.start()
	if not require(script.Parent.Parent.Flags).enabled("events") then
		return -- kill switch (Flags.events)
	end
	if RunService:IsStudio() then
		-- DevRush(seconds): start a rush now for that many seconds (0 or nil ends it).
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevRush"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(seconds: number?)
			devEndsAt = if seconds and seconds > 0 then os.time() + seconds else nil
			publish()
			print(
				"[DevRush] active",
				ScrapRushService.isActive(),
				"rare x",
				ScrapRushService.rareMultiplier()
			)
		end)
	end
	publish()
	task.spawn(function()
		while true do
			task.wait(5)
			publish()
		end
	end)
end

return ScrapRushService
