--!strict
-- ExploreHud (map lane M5, PLANNER item Z): one small line under the money panel, "Explored 3/9". The server keeps
-- the player attribute LandmarksFound up to date (World/LandmarkService). Nothing here is trusted for rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local LandmarkConfig = require(config:WaitForChild("Landmarks") :: ModuleScript) :: any

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "ExploreHud"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local label = Instance.new("TextLabel")
label.Name = "ExploredLabel"
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -14, 0, 190)
label.Size = UDim2.fromOffset(150, 26)
label.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
label.BackgroundTransparency = 0.3
label.TextColor3 = Color3.fromRGB(240, 240, 240)
label.Font = Enum.Font.GothamBold
label.TextSize = 16
label.Parent = gui
Instance.new("UICorner").Parent = label

local total = LandmarkConfig.count()

local function refresh()
	local found = player:GetAttribute("LandmarksFound")
	label.Text =
		string.format("Explored %d/%d", if typeof(found) == "number" then found else 0, total)
end

refresh()
player:GetAttributeChangedSignal("LandmarksFound"):Connect(refresh)
