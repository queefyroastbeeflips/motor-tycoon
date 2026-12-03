--!strict
-- CelebrateService: the "joyful moment" on the first sale (planner item F), plus smaller ones for the first purchase and
-- first contract. Listens to Ledger.funnelReached (fires once per profile per step) and tells that one client to show a
-- banner with confetti and a sound. Display only: nothing is paid here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Ledger = require(script.Parent.Ledger)

local CelebrateService = {}

local MESSAGES: { [number]: { string } } = {
	[3] = {
		"First sale!",
		"You are officially a scrapper. Keep stripping wrecks to grow your yard.",
	},
	[4] = { "First purchase!", "Your yard just got better." },
	[5] = {
		"First contract done!",
		"Contracts pay more than selling scrap. Check the board for more.",
	},
}

function CelebrateService.celebrate(player: Player, step: number)
	local message = MESSAGES[step]
	if message and player.Parent then
		Remotes.get("Celebrate")
			:FireClient(player, { title = message[1], subtitle = message[2], step = step })
	end
end

function CelebrateService.start()
	Ledger.funnelReached.Event:Connect(function(player: Player, step: number)
		CelebrateService.celebrate(player, step)
	end)
	if RunService:IsStudio() then
		-- Command-bar hook: DevCelebrate:Fire(player, step) shows the banner without playing the whole tutorial.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevCelebrate"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, step: number)
			CelebrateService.celebrate(player, step)
		end)
	end
end

return CelebrateService
