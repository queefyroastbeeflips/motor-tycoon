--!strict
-- MenuToggle: clean phone screen. On a short touch screen the six corner buttons (Stats, Sound, Yard, Codex, Paint, Map)
-- hide behind one "Menu" button, so the middle of the view stays clear. Tap Menu to show them, tap again to hide.
-- Desktop and tablets are untouched. This only flips Visible on buttons other scripts build and place; it never moves them.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "MenuToggle"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1
gui.Parent = playerGui

local menu = Instance.new("TextButton")
menu.Position = UDim2.fromOffset(70, 56)
menu.Size = UDim2.fromOffset(84, 44)
menu.BackgroundColor3 = Color3.fromRGB(70, 90, 140)
menu.TextColor3 = Color3.new(1, 1, 1)
menu.Font = Enum.Font.GothamBold
menu.TextSize = 18
menu.Text = "Menu"
menu.Visible = false
menu.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = menu

local collapsed = true
-- Buttons this script moved aside and where they came from, so it only restores its own.
local home: { [GuiObject]: Instance } = {}
local stash = Instance.new("ScreenGui")
stash.Name = "MenuStash"
stash.Enabled = false
stash.ResetOnSpawn = false
stash.Parent = playerGui

local function isCorner(d: Instance): boolean
	if not d:IsA("TextButton") or not d.Parent or not d.Parent:IsA("ScreenGui") then
		return false
	end
	local name = d.Name
	local text = d.Text
	return text == "Stats"
		or name == "YardButton"
		or name == "CodexButton"
		or name == "PaintButton"
		or name == "MapButton"
		or text == "Yard"
		or string.sub(text, 1, 6) == "Sound:"
		or string.sub(text, 1, 3) == "Map"
end

local function compact(): boolean
	-- Studio-only test switch: set the ForceCompact attribute on the local player to try the phone layout without the emulator.
	if RunService:IsStudio() and player:GetAttribute("ForceCompact") == true then
		return true
	end
	local camera = workspace.CurrentCamera
	return UserInputService.TouchEnabled and camera ~= nil and camera.ViewportSize.Y < 500
end

local function apply()
	local isCompact = compact()
	menu.Visible = isCompact
	menu.Text = if collapsed then "Menu" else "Close"
	if isCompact and collapsed then
		for _, screen in playerGui:GetChildren() do
			if screen:IsA("ScreenGui") and screen ~= gui and screen ~= stash then
				for _, child in screen:GetChildren() do
					if isCorner(child) then
						-- Moved aside instead of hidden: other scripts keep switching Visible on these buttons.
						home[child :: GuiObject] = screen
						child.Parent = stash
					end
				end
			end
		end
	else
		for button, screen in home do
			home[button] = nil
			button.Parent = screen
		end
	end
end
menu.Activated:Connect(function()
	collapsed = not collapsed
	apply()
end)

-- Other scripts build their buttons at different times; look again now and then (it is a handful of names).
task.spawn(function()
	while true do
		apply()
		task.wait(0.5)
	end
end)
