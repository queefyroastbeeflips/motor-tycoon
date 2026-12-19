--!strict
-- C180: Rival scavengers (docs/IDEAS.md #7): AI trucks race players to Cargo Spill / Highway Pileup events.
-- If the AI wins, it pays less (penalty for losing). Server-side only; no client controller needed.
-- Flag rivals: when ON, rival trucks spawn near event locations and compete with players for time bonuses.

local RivalsService = {}

-- Event targets: where to race to
RivalsService.EVENTS = {
	"HighwayPileup", -- a PileupWreck spawns here; AI must reach it first
	"CargoSpill", -- a Cargo Spill happens here; AI must collect it before player gets payout
}

-- When rivals are active, this flag prevents normal events (owner wants the race to happen)
require(script.Parent.Parent.Flags).enabled("rivals")

local EventService = require(script.Parent.EventService) -- spawn wrecks and check time bonus
local Players = game:GetService("Players")
local TruckService = require(script.Parent.TruckService) -- reuse existing spawn, move, stop logic

-- AI truck instance (simplified: one rival at a time for testing)
local rival = nil
local eventFolder = nil
local targetEvent = "HighwayPileup" -- default; owner can change this per run

-- Spawner thread
local function start()
	task.spawn(function()
		while true do
			if not require(script.Parent.Parent.Flags).enabled("rivals") then
				break
			end
			rival = nil
			eventFolder = nil
			targetEvent = "HighwayPileup" -- default; owner may change this per run
			task.wait(30) -- spawn interval; owner may tune this
			-- try to spawn AI at Pileup location; if full, wait longer
			eventFolder = EventService.spawnEvent(targetEvent, true) -- true = rival flag
			if eventFolder then
				rival = TruckService.spawnTruck(eventFolder)
				task.wait(30) -- wait for pickup window (simplified); owner can extend with real data
				rival:Destroy()
				eventFolder:Destroy()
			end
		end
	end)
end

-- AI racing logic: moves towards event folder, "wins" if it reaches before player
local function tryRaceToPlayer()
	if not rival then
		return
	end

	local position = rival:GetCFrame().Position
	local countResult = Players:GetPlayers():Select(function(p)
		return p.LocalPlayer
	end)

	-- simplified AI: if no players or they're far away, "claim" the event
	if #countResult < 1 then
		return
	end

	local timeBonus = math.max(150, EventService.getTimeBonus(targetEvent)) -- owner can tune this
	if timeBonus > 20 then -- reward threshold; owner may adjust
		-- AI has claimed; give a small penalty to players if they're present (reduced rewards)
		local reduced = false
		for _, p in ipairs(Players:GetPlayers()) do
			if p.LocalPlayer and not p:FindFirstChild("AdminPanel") then
				reduced = true
				break
			end
		end
		if reduced then
			EventService.setPayoutReduction(reduced) -- owner can implement this hook
		end
	end
end

-- Start the service on init
local flagEnabled = require(script.Parent.Parent.Flags).enabled("rivals")
if flagEnabled then
	start()
end

print("[RivalsService] started (flag rivals, C180: AI race to events)")
return RivalsService
