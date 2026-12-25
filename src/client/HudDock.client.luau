--!strict
-- HudDock (UI overhaul step 1 and 2, owner asked for a full pass): one look for the corner buttons and no leftover
-- Roblox player list. Display only: it never moves a button or changes what it does.
--   * Hides Roblox's default player list (the money in it is already in our bottom bar).
--   * Gives Stats, Sound, Yard, Codex, Paint and Map the same dark body with a gold edge, the same as the bottom bar,
--     instead of six different colours. A button that is switched on (its panel is open) keeps a brighter edge.
--   * Moves the "Explored" chip to the top right, where the player list used to be.
-- The other scripts build their buttons at different times, so this looks again now and then (a handful of names).
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local STYLED = "HudDockStyled"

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
		or name == "SettingsButton"
		or text == "Yard"
		or text == "Codex"
		or text == "Paint"
		or string.sub(text, 1, 6) == "Sound:"
		or string.sub(text, 1, 3) == "Map"
end

local function applyButtonStyle(button: TextButton)
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.INK
	button.BackgroundTransparency = 0.08
	button.TextColor3 = pal.TEXT
	button.AutoButtonColor = true
	local edge = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	edge.Color = pal.GOLD
	edge.Transparency = 0.45
	edge.Thickness = 1.5
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = button
end

local function style(button: TextButton)
	if button:GetAttribute(STYLED) then
		return
	end
	button:SetAttribute(STYLED, true)
	applyButtonStyle(button)
end

local function applyExploredStyle(explored: TextLabel)
	local pal = UiKit.PALETTE
	explored.BackgroundColor3 = pal.INK
	explored.BackgroundTransparency = 0.1
	local edge = explored:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	edge.Color = pal.GOLD
	edge.Transparency = 0.45
	edge.Thickness = 1.5
	edge.Parent = explored
end

local function sweep()
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") then
			for _, child in screen:GetChildren() do
				if isCorner(child) then
					style(child :: TextButton)
				end
			end
			local explored = screen:FindFirstChild("ExploredLabel")
			if explored and explored:IsA("TextLabel") and not explored:GetAttribute(STYLED) then
				explored:SetAttribute(STYLED, true)
				explored.Position = UDim2.new(1, -14, 0, 14)
				applyExploredStyle(explored)
			end
		end
	end
end

UiKit.onPaletteChanged(function()
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") then
			for _, child in screen:GetChildren() do
				if child:IsA("TextButton") and child:GetAttribute(STYLED) == true then
					applyButtonStyle(child)
				end
			end
			local explored = screen:FindFirstChild("ExploredLabel")
			if explored and explored:IsA("TextLabel") and explored:GetAttribute(STYLED) == true then
				applyExploredStyle(explored)
			end
		end
	end
end)

-- The core list can refuse until the game has started, so keep trying for a while.
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

task.spawn(function()
	while true do
		sweep()
		task.wait(0.75)
	end
end)
