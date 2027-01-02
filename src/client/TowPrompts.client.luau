--!strict
-- "Hook wreck" showed on every car wreck, even to someone who owns no tow truck. Hide it on this screen until your
-- truck is the Tow Truck. The reach is changed, not Enabled, because the server switches Enabled itself.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player: Player = Players.LocalPlayer
local reach: { [ProximityPrompt]: number } = setmetatable({}, { __mode = "k" }) :: any -- [prompt] = the distance the server gave it

while true do
	local towing = Workspace:FindFirstChild("TowTruck_" .. player.Name) ~= nil
	for _, model in CollectionService:GetTagged("Salvage") do
		local body = model:FindFirstChild("Body")
		local prompt = body and body:FindFirstChild("TowPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			local maxReach = reach[prompt]
			if maxReach == nil then
				maxReach = prompt.MaxActivationDistance
				reach[prompt] = maxReach
			end
			prompt.MaxActivationDistance = if towing then maxReach else 0
		end
	end
	task.wait(1)
end
