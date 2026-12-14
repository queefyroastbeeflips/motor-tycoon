--!strict
-- Settings panel (docs/LAUNCH_SPECS.md L4). A "Settings" corner button opens a small panel with the settings that do
-- something today (Config/Settings `shown`). Each change is shown at once (local attribute) and sent to the server,
-- which checks it, saves it in the profile and sends it back as the same attribute, so it follows the player to every
-- device. This script also applies the ones that have no other owner: other players' name tags (TitleTag).
-- Sound effects volume is applied by AudioFx, reduced motion by Combo and Celebrate, sprint toggle by Sprint.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Settings = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Settings")
)
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local BODY = UiTheme.COLOR.PanelBg
local ROW = UiTheme.COLOR.CardBg
local GOLD = UiTheme.COLOR.Amber

local gui = Instance.new("ScreenGui")
gui.Name = "SettingsUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	UiTheme.corner(parent :: GuiObject, radius)
end

local button = Instance.new("TextButton")
button.Name = "SettingsButton"
button.Size = UDim2.fromOffset(110, 44)
button.TextSize = 16
button.Text = "Settings"
UiTheme.styleButton(button, "secondary")
button.Parent = gui

local panel = Instance.new("Frame")
panel.Name = "SettingsPanel"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.new(0.94, 0, 0.88, -10)
panel.Visible = false
UiTheme.stylePanel(panel, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
panel.Parent = gui
local fit = Instance.new("UISizeConstraint")
fit.MaxSize = Vector2.new(420, 580)
fit.Parent = panel

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(16, 10)
title.Size = UDim2.new(1, -72, 0, 36)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = UiTheme.FONT.Display
title.TextSize = 21
title.TextColor3 = GOLD
title.Text = "SETTINGS"
UiTheme.markStyled(title)
title.Parent = panel

local close = UiKit.addCloseButton(panel)
UiTheme.styleButton(close, "danger")
close.Position = UDim2.new(1, -54, 0, 10)
UiKit.closeOnB(panel)
UiKit.focusOnOpen(panel, function()
	return close
end)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(12, 60)
list.Size = UDim2.new(1, -24, 1, -72)
list.BackgroundTransparency = 1
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.ScrollingDirection = Enum.ScrollingDirection.Y
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = GOLD
list.Selectable = false
UiTheme.markStyled(list)
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function current(key: string): number | boolean
	return Settings.get(player, key, isPhone)
end

local function ready(): boolean
	return player:GetAttribute("SettingsReady") == true
		and player:GetAttribute("SaveStatus") == "ready"
end

local function change(key: string, value: number | boolean)
	if not ready() then
		return
	end
	local cleanKey, cleanValue = Settings.clean(key, value)
	if not cleanKey or cleanValue == nil then
		return
	end
	player:SetAttribute(Settings.ATTR .. cleanKey, cleanValue) -- shown now; the server's copy follows
	Remotes.get("Settings"):FireServer(cleanKey, cleanValue)
end

local function smallButton(parent: Instance, text: string, x: UDim2, width: number): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = x
	b.Size = UDim2.fromOffset(width, 44)
	b.BackgroundColor3 = Color3.fromRGB(70, 78, 96)
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 18
	b.Text = text
	b.Parent = parent
	round(b, 8)
	return b
end

local refreshers: { () -> () } = {}
for order, def in Settings.DEFS do
	if not def.shown then
		continue
	end
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -6, 0, 52)
	row.BackgroundColor3 = ROW
	row.Parent = list
	round(row, 8)
	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(10, 0)
	name.Size = UDim2.new(1, if def.kind == "toggle" then -92 else -164, 1, 0)
	name.BackgroundTransparency = 1
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Font = Enum.Font.GothamMedium
	name.TextSize = 15
	name.TextWrapped = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Text = def.label
	name.Parent = row
	if def.kind == "toggle" then
		local toggle = smallButton(row, "", UDim2.new(1, -4, 0.5, 0), 72)
		local function refresh()
			local on = current(def.key) == true
			toggle.Text = if on then "On" else "Off"
			toggle.BackgroundColor3 = if on
				then Color3.fromRGB(50, 140, 80)
				else Color3.fromRGB(85, 85, 90)
		end
		toggle.Activated:Connect(function()
			change(def.key, not (current(def.key) == true))
		end)
		table.insert(refreshers, refresh)
	else
		local plus = smallButton(row, "+", UDim2.new(1, -4, 0.5, 0), 44)
		local value = Instance.new("TextLabel")
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.new(1, -52, 0.5, 0)
		value.Size = UDim2.fromOffset(48, 44)
		value.BackgroundTransparency = 1
		value.Font = Enum.Font.GothamBold
		value.TextSize = 16
		value.TextColor3 = GOLD
		value.Parent = row
		local minus = smallButton(row, "-", UDim2.new(1, -104, 0.5, 0), 44)
		local isVolume = (def.max or 1) <= 1
		local function refresh()
			local v = current(def.key) :: number
			value.Text = if isVolume
				then string.format("%d%%", math.floor(v * 100 + 0.5))
				else string.format("%.1fx", v)
		end
		plus.Activated:Connect(function()
			change(def.key, (current(def.key) :: number) + Settings.STEP)
		end)
		minus.Activated:Connect(function()
			change(def.key, (current(def.key) :: number) - Settings.STEP)
		end)
		table.insert(refreshers, refresh)
	end
end
-- Codes (DETAILS_BOOK 13): type a code, the server checks it and answers with a toast.
do
	local row = Instance.new("Frame")
	row.LayoutOrder = 1000
	row.Size = UDim2.new(1, -6, 0, 52)
	row.BackgroundColor3 = ROW
	row.Parent = list
	round(row, 8)
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.Position = UDim2.fromOffset(8, 4)
	box.Size = UDim2.new(1, -100, 1, -8)
	box.BackgroundColor3 = BODY
	box.TextColor3 = Color3.new(1, 1, 1)
	box.PlaceholderText = "Enter a code"
	box.PlaceholderColor3 = Color3.fromRGB(150, 155, 165)
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 16
	box.Text = ""
	box.ClearTextOnFocus = false
	box.Parent = row
	round(box, 6)
	local redeem = smallButton(row, "Redeem", UDim2.new(1, -4, 0.5, 0), 84)
	redeem.TextSize = 15
	local function send()
		local text = box.Text
		if #text > 0 and #text <= 40 then
			Remotes.get("RedeemCode"):FireServer(text)
			box.Text = ""
		end
	end
	redeem.Activated:Connect(send)
	box.FocusLost:Connect(function(enter: boolean)
		if enter then
			send()
		end
	end)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible and box:IsFocused() then
			box:ReleaseFocus(false)
		end
	end)
end

local function refreshAll()
	for _, refresh in refreshers do
		refresh()
	end
end

button.Activated:Connect(function()
	if ready() then
		panel.Visible = not panel.Visible
		refreshAll()
	end
end)
local function updateAvailability()
	gui.Enabled = ready()
	if not gui.Enabled then
		panel.Visible = false
	end
end
player:GetAttributeChangedSignal("SettingsReady"):Connect(updateAvailability)
player:GetAttributeChangedSignal("SaveStatus"):Connect(updateAvailability)
updateAvailability()

player.AttributeChanged:Connect(function(attr: string)
	if string.sub(attr, 1, #Settings.ATTR) == Settings.ATTR and panel.Visible then
		refreshAll()
	end
end)

-- Other players' name tags (TitleService's TitleTag above the head).
task.spawn(function()
	while true do
		local show = current("showNameplates") == true
		for _, other in Players:GetPlayers() do
			if other ~= player and other.Character then
				local head = other.Character:FindFirstChild("Head")
				local tag = head and head:FindFirstChild("TitleTag")
				if tag and tag:IsA("BillboardGui") and tag.Enabled ~= show then
					tag.Enabled = show
				end
			end
		end
		task.wait(1)
	end
end)
