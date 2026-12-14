--!strict
-- ExploreHud (map lane M5, PLANNER item Z): one small line under the money panel, "Explored 3/9". The server keeps
-- the player attribute LandmarksFound up to date (World/LandmarkService). Nothing here is trusted for rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local LandmarkConfig = require(config:WaitForChild("Landmarks") :: ModuleScript) :: any
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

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
label.Size = UDim2.fromOffset(156, 30)
label.BackgroundColor3 = UiTheme.COLOR.PanelBg
label.BackgroundTransparency = 0.08
label.TextColor3 = UiTheme.COLOR.TextPrimary
label.Font = UiTheme.FONT.Heading
label.TextSize = 14
UiTheme.markStyled(label)
UiTheme.corner(label, 8)
UiTheme.stroke(label, UiTheme.COLOR.BorderSubtle, 1.1, 0.52)
label.Parent = gui

local total = LandmarkConfig.count()

local function refresh()
	local found = player:GetAttribute("LandmarksFound")
	label.Text =
		string.format("Explored %d/%d", if typeof(found) == "number" then found else 0, total)
end

refresh()
player:GetAttributeChangedSignal("LandmarksFound"):Connect(refresh)
