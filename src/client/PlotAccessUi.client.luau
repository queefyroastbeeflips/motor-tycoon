-- Who can visit panel (V2-8), opened by the Yard Office prompt. Display only: every change goes to the server
-- through PlotAccess and the server sends back the list in PlotAccessState.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local P = UiKit.PALETTE
local F = UiKit.FONTS

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PlotAccessUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1 -- over the HUD buttons, which cover the panel on phones (QA 78)
gui.Parent = playerGui

local frame = Instance.new("Frame")
frame.BackgroundColor3 = P.INK
frame.Visible = false
frame.Parent = gui
UiKit.fit(frame, 520, 420)
UiKit.enforce(gui)
UiKit.closeOnB(frame)
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)
local frameStroke = Instance.new("UIStroke")
frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
frameStroke.Color = P.GOLD
frameStroke.Thickness = 1.5
frameStroke.Transparency = 0.35
frameStroke.Parent = frame

local function text(parent: Instance, value: string, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Size = size
	label.Position = position
	label.BackgroundTransparency = 1
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = F.REGULAR
	label.Text = value
	label.Parent = parent
	return label
end

local function button(parent: Instance, value: string, size: UDim2, position: UDim2): TextButton
	local made = Instance.new("TextButton")
	made.Size = size
	made.Position = position
	made.BackgroundColor3 = P.DISABLED
	made.TextColor3 = P.TEXT
	made.TextScaled = true
	made.Font = F.BOLD
	made.Text = value
	made.Parent = parent
	Instance.new("UICorner", made).CornerRadius = UDim.new(0, 8)
	UiKit.wireFeedback(made, "click")
	return made
end

text(frame, Strings.t("PLOT_TITLE"), UDim2.new(1, -70, 0, 30), UDim2.fromOffset(12, 6))
text(frame, Strings.t("PLOT_DESC"), UDim2.new(1, -24, 0, 30), UDim2.fromOffset(12, 40))
local close = button(frame, Strings.t("CLOSE"), UDim2.fromOffset(44, 44), UDim2.new(1, -52, 0, 4))
close.Name = "Close"
close.BackgroundColor3 = P.RED
close.Activated:Connect(function()
	frame.Visible = false
end)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -20, 1, -132)
list.Position = UDim2.fromOffset(10, 76)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Selectable = false
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = frame
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.Parent = list

local clear =
	button(frame, Strings.t("PLOT_CLEAR"), UDim2.fromOffset(180, 44), UDim2.new(0, 10, 1, -50))
clear.Activated:Connect(function()
	Remotes.get("PlotAccess"):FireServer("clear")
end)

UiKit.focusOnOpen(frame, function()
	return close
end)

local function render(rows)
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if #rows == 0 then
		text(list, Strings.t("PLOT_EMPTY"), UDim2.new(1, -8, 0, 30), UDim2.new())
		return
	end
	for _, row in rows do
		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, -8, 0, 48)
		line.BackgroundColor3 = Color3.fromRGB(46, 49, 58)
		line.Parent = list
		Instance.new("UICorner", line).CornerRadius = UDim.new(0, 8)
		text(line, row.name, UDim2.new(1, -200, 0, 26), UDim2.fromOffset(8, 11))
		for i, choice in
			{ { "trusted", Strings.t("PLOT_TRUST") }, { "blocked", Strings.t("PLOT_BLOCK") } }
		do
			local role, word = choice[1], choice[2]
			local on = row.role == role
			local made = button(
				line,
				if on then Strings.t("PLOT_UNDO") else word,
				UDim2.fromOffset(88, 44),
				UDim2.new(1, -190 + (i - 1) * 94, 0, 2)
			)
			if on then
				made.BackgroundColor3 = if role == "trusted"
					then Color3.fromRGB(50, 140, 80)
					else Color3.fromRGB(150, 60, 60)
				made.Text = if role == "trusted"
					then Strings.t("PLOT_TRUSTED")
					else Strings.t("PLOT_BLOCKED")
			end
			made.Activated:Connect(function()
				Remotes.get("PlotAccess")
					:FireServer("set", row.userId, if on then "visitor" else role)
			end)
		end
	end
	if
		frame.Visible
		and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
		and not (GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame))
	then
		GuiService.SelectedObject = clear
	end
end

Remotes.get("PlotAccessState").OnClientEvent:Connect(function(payload: any)
	if typeof(payload) ~= "table" or typeof(payload.rows) ~= "table" then
		return
	end
	if payload.open == true then
		frame.Visible = true
	end
	if frame.Visible then
		render(payload.rows)
	end
end)
