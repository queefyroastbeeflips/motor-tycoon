--!strict
-- ObjectiveService: tracks onboarding objectives. Services call report(player, eventId) when something
-- relevant happens. Completion is saved in PlayerData.tutorial.done so it survives rejoining.
-- The client only displays the current objective; it cannot complete or reward anything.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Objectives = require(ReplicatedStorage.Shared.Config.Objectives)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)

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
		Remotes.get("Objective"):FireClient(player, { index = #Objectives, total = #Objectives })
	end
end

function ObjectiveService.report(player: Player, eventId: string)
	local data = DataService.get(player)
	if not data or data.tutorial.done[eventId] then
		return
	end
	for _, objective in Objectives do
		if objective.id == eventId then
			data.tutorial.done[eventId] = true
			if objective.reward > 0 then
				Ledger.source(player, "objective", objective.reward)
			end
			DataService.markDirty(player)
			local suffix = if objective.reward > 0
				then string.format(" (+$%d)", objective.reward)
				else ""
			NotifyService.send(player, "Objective complete!" .. suffix)
			ObjectiveService.sendState(player)
			return
		end
	end
end

function ObjectiveService.start()
	local function onAdded(player: Player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(0.25)
			end
			if player.Parent then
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
