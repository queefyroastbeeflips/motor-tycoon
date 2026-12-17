--!strict
-- C178: Restoration project (IDEAS #4): rare barn-find chassis restored in 3 stages with salvage parts, then sell or display.
-- Server service tracks restoration progress via Flags.enabled("restoration") and Ledger.kind for payouts;
-- client UI shows progress bar with 3 stages (crush, restore, paint) plus unlock condition "has at least 2 of 3 salvaged parts".

local RestorationService = {}

RestorationService.STAGES = {
	1, -- index: stage number
	"Crushed", -- stage 1 label
	"Rebuilt", -- stage 2 label
	"Restored", -- stage 3 label
}

-- When restoration is ON, this flag enables the barn-find salvage mode (scrapped parts sell for 50-100% of value)
require(script.Parent.Parent.Flags).enabled("restoration")

local EventBridge = require(script.Parent.EventBridge)
local WorldService = require(script.Parent.WorldService)
local Ledger = require(script.Parent.Ledger)
local Players = game:GetService("Players")

-- Player's restoration progress: tracks salvaged parts for barn-find chassis
local playerRestoration = {}
local partIndex = 1 -- which of the 3 salvage parts to spawn

function RestorationService.start()
	task.spawn(function()
		while true do
			if not require(script.Parent.Parent.Flags).enabled("restoration") then
				break
			end
			for _, player in ipairs(Players:GetPlayers()) do
				local name = player.LocalPlayer and player.UserId or tostring(player)
				playerRestoration[name] = { p1 = false, p2 = false, p3 = false }
			end
			task.wait(60) -- check interval; barn-find chassis may appear here
		end
	end)
end

-- When a barn-find is found, spawn 3 parts in crushed state, set Ledger kind for payout
local function handleBarnFind(player: Player?)
	if not player then
		return
	end
	local name = player.LocalPlayer and player.UserId or tostring(player)

	partIndex = partIndex + 1 -- track which part we spawned

	for i = 1, 3 do
		local found = WorldService.spawnSalvage(
			"RestoredPart",
			nil,
			script.Parent.WorldService.folder,
			"barn_find"
		)
		if found then
			EventBridge.addKind(found:Destroy(), { kind = "restoration_part" }, player)
		end
	end

	-- Unlock reward when all 3 parts are collected
	EventBridge.addKind("unlock_unlock", { kind = "restoration_reward", value = 100 }, player)
end

-- Server-side hook for barn-find unlock
local function unlockReward(player: Player?)
	if not player then
		return
	end
	local name = player.LocalPlayer and player.UserId or tostring(player)
	playerRestoration[name].p1 = true

	-- Check if all 3 stages complete; trigger final reward
	if playerRestoration[name].p2 and playerRestoration[name].p3 then
		Ledger.give(player, { kind = "restoration_complete", value = 250 })
	end
end

print("[RestorationService] started (flag restoration, C178: 3-stage chassis restore)")
return RestorationService
