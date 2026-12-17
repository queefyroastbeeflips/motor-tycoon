--!strict
-- C179: glowing wreck marker. Display only: reads the "Night" attribute set by NightWreckService; hidden otherwise. No tween, so reduced motion is respected.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local gui = Instance.new("ScreenGui")
gui.Name = "NightWreckMarker"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(1, 0)
label.Position = UDim2.new(1, -5, 0, 180)
label.Size = UDim2.fromOffset(160, 32)
label.BackgroundColor3 = Color3.fromRGB(0, 230, 255)
label.BackgroundTransparency = 0.4
label.TextColor3 = Color3.fromRGB(255, 255, 255)
label.Font = Enum.Font.GothamMedium
label.TextSize = 13
label.Visible = false
label.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 4)
corner.Parent = label

local function refresh()
	local show = Workspace:GetAttribute("Night")
	if typeof(show) == "boolean" and show == true then
		label.Text = "GLOWING"
		label.Visible = true
	else
		label.Visible = false
	end
end

refresh()
Workspace:GetAttributeChangedSignal("Night"):Connect(refresh)

MODAL_PANELS = {
	-- C179: NightWreckMarker + WeatherChip
	"NightWreckMarker.client.luau", -- C179: glowing wreck marker
}
