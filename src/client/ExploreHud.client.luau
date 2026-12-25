--!strict
-- ExploreHud (map lane M5, PLANNER item Z): one small line under the money panel, "Explored 3/9". The server keeps
-- the player attribute LandmarksFound up to date (World/LandmarkService). Nothing here is trusted for rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local shared = ReplicatedStorage:WaitForChild("Shared")
local config = shared:WaitForChild("Config")
local LandmarkConfig = require(config:WaitForChild("Landmarks") :: ModuleScript) :: any
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local initPal = UiKit.PALETTE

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
label.BackgroundColor3 = initPal.INK
label.BackgroundTransparency = 0.3
label.TextColor3 = initPal.TEXT
label.Font = UiKit.FONTS.BOLD
label.TextSize = 16
label.Parent = gui
Instance.new("UICorner").Parent = label

local total = LandmarkConfig.count()

local function applyPalette()
	local pal = UiKit.PALETTE
	label.BackgroundColor3 = pal.INK
	label.TextColor3 = pal.TEXT
end

UiKit.onPaletteChanged(applyPalette)

local function refresh()
	local found = player:GetAttribute("LandmarksFound")
	label.Text =
		Strings.fmt("EXPLORED_HUD_FMT", if typeof(found) == "number" then found else 0, total)
end

refresh()
player:GetAttributeChangedSignal("LandmarksFound"):Connect(refresh)
