--!strict
-- TruckHelp button (docs/LAUNCH_SPECS.md L9): one small button beside the Stats button. It reads "Bring truck", or
-- "Flip truck" while your own truck is tipped over and you are near it. Display only: the server decides everything
-- (TruckHelpService) and says why when it refuses.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local TruckHelp = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("TruckHelp")
)
local Strings = require(script.Parent:WaitForChild("Strings"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "TruckHelp"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "TruckHelpButton"
button.Position = UDim2.fromOffset(130, 240) -- beside the Stats button (12, 240, 110 wide), not on top of it
button.Size = UDim2.fromOffset(130, 44) -- 44 px minimum touch target (bible 26.2)
button.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
button.BackgroundTransparency = 0.08
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 15
button.Text = Strings.t("TRUCK_BRING")
button.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = button
-- Short screens: Stats moves up to y 100, so this follows it.
do
	local camera = Workspace.CurrentCamera
	if camera then
		local function layout()
			button.Position =
				UDim2.fromOffset(130, if camera.ViewportSize.Y < 500 then 100 else 240)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end
local edge = Instance.new("UIStroke")
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Color = Color3.fromRGB(255, 205, 60)
edge.Thickness = 1.5
edge.Parent = button

local mode = "recall"

local function ownTruck(): Model?
	for _, child in Workspace:GetChildren() do
		if
			child:IsA("Model")
			and child:GetAttribute("OwnerUserId") == player.UserId
			and child:GetAttribute("VehicleType") ~= nil
			and child.PrimaryPart
		then
			return child
		end
	end
	return nil
end

local function update()
	gui.Enabled = ReplicatedStorage:GetAttribute("TruckHelpActive") == true
	local truck = ownTruck()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local chassis = truck and truck.PrimaryPart
	local tipped = chassis ~= nil
		and root ~= nil
		and root:IsA("BasePart")
		and TruckHelp.isTipped(chassis.CFrame.UpVector.Y)
		and (root.Position - chassis.Position).Magnitude <= TruckHelp.FLIP_RANGE
	mode = if tipped then "flip" else "recall"
	button.Text = if tipped then Strings.t("TRUCK_FLIP") else Strings.t("TRUCK_BRING")
end

button.Activated:Connect(function()
	Remotes.get("TruckHelp"):FireServer(mode)
end)

task.spawn(function()
	while true do
		update()
		task.wait(0.5)
	end
end)
