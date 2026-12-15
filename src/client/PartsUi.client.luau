-- Truck parts panel (opened by the Starter Garage "Truck parts" prompt, key G). Display only: Buy and Fit go to the
-- server through PartsAction and the server decides everything. State arrives in PartsState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Parts = require(Shared:WaitForChild("Config"):WaitForChild("Parts"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PartsUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5 -- over the HUD: on phones the Yard / Codex / Paint row covered the title
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
frame.Size = UDim2.fromOffset(520, 440)
frame.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
frame.Visible = false
frame.Parent = gui
local UiKit = require(script.Parent:WaitForChild("UiKit"))
UiKit.fit(frame, 520, 440)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
UiKit.focusOnOpen(frame, function()
	for _, d in frame:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and d.Name ~= "Close" then
			return d
		end
	end
	return frame:FindFirstChild("Close") :: GuiObject?
end)
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 0, 40)
title.Position = UDim2.fromOffset(12, 4)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.new(1, 1, 1)
title.TextScaled = true
title.Font = Enum.Font.GothamBold
title.Text = "Truck Parts"
title.Parent = frame

local close = Instance.new("TextButton")
close.Name = "Close"
close.Size = UDim2.fromOffset(44, 44)
close.Position = UDim2.new(1, -50, 0, 4)
close.BackgroundColor3 = Color3.fromRGB(140, 55, 55)
close.TextColor3 = Color3.new(1, 1, 1)
close.TextScaled = true
close.Text = "X"
close.Parent = frame
close.Activated:Connect(function()
	frame.Visible = false
end)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -60)
list.Position = UDim2.fromOffset(10, 52)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.Selectable = false
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list

type RecipeRow = { id: string, name: string, text: string, done: boolean }
type State = {
	owned: { [string]: boolean },
	fitted: { [string]: string },
	recipes: { RecipeRow },
}
local state: State = { owned = {}, fitted = {}, recipes = {} }

local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	bold: boolean?
)
	local l = Instance.new("TextLabel")
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = if bold then Enum.Font.GothamBold else Enum.Font.Gotham
	l.Text = text
	l.Parent = parent
	return l
end

local function render()
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local tierValue = player:GetAttribute("Tier")
	local tier = if typeof(tierValue) == "number" then tierValue else 0
	local order = 0
	-- Upgrades built from wreck parts (flag recipes; the server sends no rows while it is off). Shown first.
	for i, recipe in state.recipes do
		local row = Instance.new("Frame")
		row.LayoutOrder = i
		row.Size = UDim2.new(1, -8, 0, 50)
		row.BackgroundColor3 = Color3.fromRGB(62, 52, 40)
		row.Parent = list
		local rowCorner = Instance.new("UICorner")
		rowCorner.CornerRadius = UDim.new(0, 6)
		rowCorner.Parent = row
		label(
			row,
			recipe.name,
			UDim2.new(1, -130, 0.5, 0),
			UDim2.fromOffset(8, 2),
			Color3.new(1, 1, 1),
			true
		)
		label(
			row,
			recipe.text,
			UDim2.new(1, -130, 0.4, 0),
			UDim2.new(0, 8, 0.56, 0),
			Color3.fromRGB(215, 200, 170)
		)
		local button = Instance.new("TextButton")
		button.Size = UDim2.fromOffset(110, 44)
		button.Position = UDim2.new(1, -118, 0, 3)
		button.TextColor3 = Color3.new(1, 1, 1)
		button.TextScaled = true
		button.Font = Enum.Font.GothamBold
		button.Text = if recipe.done then "Built" else "Build"
		button.BackgroundColor3 = if recipe.done
			then Color3.fromRGB(85, 85, 90)
			else Color3.fromRGB(170, 110, 40)
		button.AutoButtonColor = not recipe.done
		button.Parent = row
		local buttonCorner = Instance.new("UICorner")
		buttonCorner.CornerRadius = UDim.new(0, 6)
		buttonCorner.Parent = button
		if not recipe.done then
			button.Activated:Connect(function()
				Remotes.get("PartsAction"):FireServer("build", recipe.id)
			end)
		end
	end
	for _, slot in Parts.SLOTS do
		order += 1
		local header = Instance.new("Frame")
		header.LayoutOrder = order * 100
		header.Size = UDim2.new(1, -8, 0, 26)
		header.BackgroundTransparency = 1
		header.Parent = list
		label(
			header,
			string.upper(Parts.SLOT_NAMES[slot] or slot),
			UDim2.fromScale(1, 1),
			UDim2.new(),
			Color3.fromRGB(240, 190, 70),
			true
		)
		for i, part in Parts.inSlot(slot) do
			local owned = state.owned[part.id] == true
			local fitted = state.fitted[slot] == part.id
			local locked = not owned and tier < part.unlockTier
			local row = Instance.new("Frame")
			row.LayoutOrder = order * 100 + i
			row.Size = UDim2.new(1, -8, 0, 50)
			row.BackgroundColor3 = if fitted
				then Color3.fromRGB(40, 70, 52)
				else Color3.fromRGB(46, 49, 58)
			row.Parent = list
			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 6)
			rowCorner.Parent = row
			label(
				row,
				part.name,
				UDim2.new(1, -130, 0.5, 0),
				UDim2.fromOffset(8, 2),
				Color3.new(1, 1, 1),
				true
			)
			label(
				row,
				part.blurb,
				UDim2.new(1, -130, 0.4, 0),
				UDim2.new(0, 8, 0.56, 0),
				Color3.fromRGB(170, 175, 190)
			)

			local button = Instance.new("TextButton")
			button.Size = UDim2.fromOffset(110, 44)
			button.Position = UDim2.new(1, -118, 0, 3)
			button.TextColor3 = Color3.new(1, 1, 1)
			button.TextScaled = true
			button.Font = Enum.Font.GothamBold
			button.Parent = row
			local buttonCorner = Instance.new("UICorner")
			buttonCorner.CornerRadius = UDim.new(0, 6)
			buttonCorner.Parent = button
			if fitted then
				button.Text = "Fitted"
				button.BackgroundColor3 = Color3.fromRGB(85, 85, 90)
				button.AutoButtonColor = false
			elseif owned then
				button.Text = "Fit"
				button.BackgroundColor3 = Color3.fromRGB(60, 110, 170)
				button.Activated:Connect(function()
					Remotes.get("PartsAction"):FireServer("fit", part.id)
				end)
			elseif locked then
				button.Text = string.format("Tier %d", part.unlockTier)
				button.BackgroundColor3 = Color3.fromRGB(85, 85, 90)
				button.AutoButtonColor = false
			else
				button.Text = "Buy " .. UiKit.money(part.price)
				button.BackgroundColor3 = Color3.fromRGB(50, 140, 80)
				button.Activated:Connect(function()
					Remotes.get("PartsAction"):FireServer("buy", part.id)
				end)
			end
		end
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = close
	end
end

Remotes.get("PartsState").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local data = payload :: { owned: unknown, fitted: unknown, recipes: unknown, open: unknown }
	if typeof(data.owned) == "table" and typeof(data.fitted) == "table" then
		state = {
			owned = data.owned :: { [string]: boolean },
			fitted = data.fitted :: { [string]: string },
			recipes = if typeof(data.recipes) == "table" then data.recipes :: { RecipeRow } else {},
		}
	end
	if data.open == true then
		frame.Visible = true
	end
	if frame.Visible then
		render()
	end
end)
