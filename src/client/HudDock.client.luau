--!strict
-- HudDock (UI overhaul step 1 and 2, owner asked for a full pass): one look for the corner buttons and no leftover
-- Roblox player list. Display only: it never moves a button or changes what it does.
--   * Hides Roblox's default player list (the money in it is already in our bottom bar).
--   * Gives Stats, Sound, Yard, Codex, Paint and Map the same dark body with a gold edge, the same as the bottom bar,
--     instead of six different colours. A button that is switched on (its panel is open) keeps a brighter edge.
--   * Moves the "Explored" chip to the top right, where the player list used to be.
-- The other scripts build their buttons at different times, so this looks again now and then (a handful of names).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local STYLED = "HudDockStyled"

local function isCorner(d: Instance): boolean
	if not d:IsA("TextButton") or not d.Parent then
		return false
	end
	local parent = d.Parent
	local inMenuGrid = parent:IsA("Frame")
		and parent.Name == "MenuGrid"
		and parent.Parent ~= nil
		and parent.Parent.Name == "MenuToggle"
	if not (parent:IsA("ScreenGui") or inMenuGrid) then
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

local function applyTextConstraint(obj: TextLabel | TextButton, baseMax: number)
	local target: any = obj
	target.TextScaled = true
	target.TextWrapped = true
	target.TextTruncate = Enum.TextTruncate.AtEnd
	if not obj:FindFirstChildOfClass("UIPadding") then
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 4)
		pad.PaddingRight = UDim.new(0, 4)
		pad.PaddingTop = UDim.new(0, 2)
		pad.PaddingBottom = UDim.new(0, 2)
		pad.Parent = obj
	end
	local limit = obj:FindFirstChildOfClass("UITextSizeConstraint")
		or Instance.new("UITextSizeConstraint")
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.MaxTextSize = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(baseMax))
	limit.Parent = obj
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
	applyTextConstraint(button, 16)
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
	explored.TextColor3 = pal.TEXT
	local edge = explored:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	edge.Color = pal.GOLD
	edge.Transparency = 0.45
	edge.Thickness = 1.5
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Parent = explored
	applyTextConstraint(explored, 16)
end

local function refreshTextScale()
	for _, d in playerGui:GetDescendants() do
		if
			(d:IsA("TextButton") or (d:IsA("TextLabel") and d.Name == "ExploredLabel"))
			and d:GetAttribute(STYLED) == true
		then
			applyTextConstraint(d :: TextButton | TextLabel, 16)
		end
	end
end

local function sweep()
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") then
			for _, child in screen:GetDescendants() do
				if isCorner(child) then
					style(child :: TextButton)
				end
			end
			local explored = screen:FindFirstChild("ExploredLabel")
			if explored and explored:IsA("TextLabel") and not explored:GetAttribute(STYLED) then
				explored:SetAttribute(STYLED, true)
				applyExploredStyle(explored)
			end
		end
	end
end

local function applyPalette()
	for _, screen in playerGui:GetChildren() do
		if screen:IsA("ScreenGui") then
			for _, child in screen:GetDescendants() do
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
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(refreshTextScale)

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
