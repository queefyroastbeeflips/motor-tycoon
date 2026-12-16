--!strict
-- ObjectiveService: tracks onboarding objectives. Services call report(player, eventId) when something
-- relevant happens. Completion is saved in PlayerData.tutorial.done so it survives rejoining.
-- The client only displays the current objective; it cannot complete or reward anything.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Objectives = require(ReplicatedStorage.Shared.Config.Objectives)
local ObjectiveLine = require(ReplicatedStorage.Shared.Config.ObjectiveLine)
local Pin = require(ReplicatedStorage.Shared.Config.Pin)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local Tiers = require(ReplicatedStorage.Shared.Config.Tiers)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local Badges = require(ReplicatedStorage.Shared.Config.Badges)

local ObjectiveService = {}

local function currentIndex(done: { [string]: boolean }): number?
	for index, objective in Objectives do
		if not done[objective.id] then
			return index
		end
	end
	return nil
end

-- Sends the first unfinished objective (or a "done" state) to the player's HUD.
function ObjectiveService.sendState(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local index = currentIndex(data.tutorial.done)
	if index then
		Remotes.get("Objective"):FireClient(player, {
			index = index,
			total = #Objectives,
			text = Objectives[index].text,
		})
	else
		-- Starter goals done: keep pointing at the pinned item, else the next rung of the upgrade ladder.
		local rung, pinned = Pin.current(data.pinnedGoal, data.unlocks)
		if rung then
			local needEarned = nil
			if rung.tier > Tiers.of(data.unlocks) then
				for _, entry in Progression do
					if entry.tier == rung.tier then
						needEarned = entry.earned
					end
				end
			end
			Remotes.get("Objective"):FireClient(player, {
				upgrade = {
					name = rung.name,
					shopName = rung.shopName,
					price = rung.price,
					needEarned = needEarned,
					tier = rung.tier,
					pinned = pinned,
				},
			})
		else
			Remotes.get("Objective")
				:FireClient(player, { index = #Objectives, total = #Objectives })
		end
	end
end

function ObjectiveService.report(player: Player, eventId: string)
	pcall(function() -- C93: any reported event is a good moment to look at the Legend quest
		require(script.Parent.LegendQuestService).check(player)
		require(script.Parent.CosmeticTrackService).check(player)
	end)
	local data = DataService.get(player)
	if not data then
		return
	end
	-- A sale after the first truck haul is the "sell your load" step (LAUNCH_SPECS L11).
	if eventId == "sell" and data.tutorial.done.haul and not data.tutorial.done.sell_load then
		ObjectiveService.report(player, "sell_load")
	end
	if data.tutorial.done[eventId] then
		return
	end
	for _, objective in Objectives do
		if objective.id == eventId then
			data.tutorial.done[eventId] = true
			pcall(
				function() -- C148: onboarding funnel, log-only (flag telemetry); the first time a step is done
					local T = require(script.Parent.TelemetryService)
					local secs = T.secondsIn(player, os.clock())
					if eventId == "salvage" then
						T.report(
							player,
							"firstDismantle",
							{ objectId = "tutorial", secondsIn = secs }
						)
					elseif eventId == "haul" then
						T.report(player, "firstHaul", { region = "tutorial", secondsIn = secs })
					elseif eventId == "place_machine" then
						T.report(
							player,
							"firstMachine",
							{ machineId = "tutorial", secondsIn = secs }
						)
					end
				end
			)
			local badge = Badges.OBJECTIVE[eventId]
			if badge then
				BadgeAwardService.award(player, badge)
			end
			if objective.reward > 0 then
				Ledger.source(player, "objective", objective.reward)
			end
			DataService.markDirty(player)
			NotifyService.send(player, ObjectiveLine.complete(data.tutorial.done, objective.reward))
			ObjectiveService.sendState(player)
			return
		end
	end
end

-- Which purchase goals an item that is already owned satisfies.
local OWNED_GOALS: { [string]: string } = {
	UtilityTrailer = "buy_trailer",
	HeavyPickup = "buy_big_truck",
	Offroad4x4 = "buy_big_truck",
	Flatbed = "buy_big_truck",
	CuttingTorch = "buy_tool",
	HandCart = "buy_tool",
	MetalDetector = "buy_tool",
}

-- A save can own things from before their goal existed. Shops do not sell most of them twice, so that goal could
-- never finish. Mark it done on joining, without the reward and without a message.
function ObjectiveService.backfill(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local done = data.tutorial.done
	local changed = false
	local function mark(id: string)
		if not done[id] then
			done[id] = true
			changed = true
		end
	end
	for itemId, goal in OWNED_GOALS do
		if data.unlocks["owned_" .. itemId] then
			mark(goal)
		end
	end
	for _, placed in data.plot.placed do
		mark("buy_machine")
		mark("place_machine")
		if placed.machineId == "MetalPress" then
			mark("buy_press")
		end
	end
	if (data.inventory.machine_MetalPress or 0) > 0 then
		mark("buy_machine")
		mark("buy_press")
	end
	-- Progress that was already made reports nothing a second time.
	if data.unlocks.tier_1 then
		mark("reach_tier1")
	end
	if (data.stats.contractsDone or 0) > 0 then
		mark("first_contract")
	end
	-- Steps added in the L11 reorder (2026-12-08): an older save that is past them is not sent back.
	if (data.stats.salvageDismantled or 0) >= 3 then
		mark("strip_more")
	end
	if done.haul and done.sell then
		mark("sell_load")
	end
	if done.buy_tool and (data.stats.salvageDismantled or 0) >= 10 then
		mark("use_torch")
	end
	if changed then
		DataService.markDirty(player)
	end
end

-- Pin a shop item as the goal ("" or nil clears). Returns whether the pin changed.
function ObjectiveService.setPin(player: Player, itemId: string?): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	if itemId == nil or itemId == "" then
		data.pinnedGoal = nil
		player:SetAttribute("PinnedGoal", nil)
		DataService.markDirty(player)
		NotifyService.send(player, "Pin cleared.")
		ObjectiveService.sendState(player)
		return true
	end
	if not Pin.canPin(itemId, data.unlocks) then
		return false
	end
	data.pinnedGoal = itemId
	player:SetAttribute("PinnedGoal", itemId)
	DataService.markDirty(player)
	local name = Pin.nameOf(itemId)
	if currentIndex(data.tutorial.done) then
		NotifyService.send(
			player,
			string.format("Pinned: %s. It shows on your goal line after the starter goals.", name)
		)
	else
		NotifyService.send(player, string.format("Pinned: %s", name))
	end
	ObjectiveService.sendState(player)
	return true
end

-- Called after every successful purchase: buying the pinned item clears the pin with a cheer.
function ObjectiveService.onPurchased(player: Player, itemId: string)
	local data = DataService.get(player)
	if not data or data.pinnedGoal ~= itemId then
		return
	end
	data.pinnedGoal = nil
	player:SetAttribute("PinnedGoal", nil)
	DataService.markDirty(player)
	Remotes.get("Celebrate")
		:FireClient(player, { title = "Goal reached!", subtitle = Pin.nameOf(itemId) })
end

function ObjectiveService.start()
	Remotes.get("PinGoal").OnServerEvent:Connect(function(player: Player, itemId: unknown)
		if not RateLimit.allow(player, "PinGoal") then
			return
		end
		if itemId ~= nil and (typeof(itemId) ~= "string" or #itemId > 64) then
			return
		end
		ObjectiveService.setPin(player, itemId :: string?)
	end)
	local function onAdded(player: Player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(0.25)
			end
			if player.Parent then
				local data = DataService.get(player)
				player:SetAttribute("PinnedGoal", if data then data.pinnedGoal else nil)
				ObjectiveService.backfill(player)
				ObjectiveService.sendState(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
end

return ObjectiveService
