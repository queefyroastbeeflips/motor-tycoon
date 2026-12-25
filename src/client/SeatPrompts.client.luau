--!strict
-- While you are driving, your own truck's bed prompts (Load / Unload cargo) sat over the road ahead. Hide them
-- on this screen only until you get out. The server still checks every use.
local Players = game:GetService("Players")

local Strings = require(script.Parent:WaitForChild("Strings"))

local player = Players.LocalPlayer
local hidden: { ProximityPrompt } = {}

local function restore()
	for _, prompt in hidden do
		prompt.Enabled = true
	end
	table.clear(hidden)
end

while true do
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local vehicle = seat and seat:IsA("VehicleSeat") and seat:FindFirstAncestorOfClass("Model")
	if vehicle then
		for _, child in vehicle:GetDescendants() do
			if
				child:IsA("ProximityPrompt")
				and child.ObjectText == Strings.t("CARGO_PICKUP_BED")
				and child.Enabled
			then
				child.Enabled = false
				table.insert(hidden, child)
			end
		end
	else
		restore()
	end
	task.wait(0.3)
end
