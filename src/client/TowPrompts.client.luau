--!nonstrict
-- "Hook wreck" showed on every car wreck, even to someone who owns no tow truck. Hide it on this screen until your
-- truck is the Tow Truck. The reach is changed, not Enabled, because the server switches Enabled itself.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local reach = setmetatable({}, { __mode = "k" }) -- [prompt] = the distance the server gave it

while true do
	local towing = Workspace:FindFirstChild("TowTruck_" .. player.Name) ~= nil
	for _, model in CollectionService:GetTagged("Salvage") do
		local body = model:FindFirstChild("Body")
		local prompt = body and body:FindFirstChild("TowPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			reach[prompt] = reach[prompt] or prompt.MaxActivationDistance
			prompt.MaxActivationDistance = if towing then reach[prompt] else 0
		end
	end
	task.wait(1)
end
