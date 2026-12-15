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
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local isPhone = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local P = UiKit.PALETTE
local F = UiKit.FONTS
local BODY = P.INK
local ROW = P.ROW
local GOLD = P.GOLD

local gui = Instance.new("ScreenGui")
gui.Name = "SettingsUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 0
gui.Parent = playerGui

local function round(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local button = Instance.new("TextButton")
button.Name = "SettingsButton"
button.Size = UDim2.fromOffset(110, 44)
button.BackgroundColor3 = Color3.fromRGB(70, 90, 140)
button.TextColor3 = Color3.new(1, 1, 1)
button.Font = Enum.Font.GothamBold
button.TextSize = 16
button.Text = Strings.t("SETTINGS_BUTTON")
button.Parent = gui
round(button, 8)
-- Under the Sound button (y 292), same column; short screens follow the other corner buttons up.
do
	local camera = workspace.CurrentCamera
	if camera then
		local function layout()
			button.Position = UDim2.fromOffset(12, if camera.ViewportSize.Y < 500 then 256 else 344)
		end
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
		layout()
	end
end

local panel = Instance.new("Frame")
panel.Name = "SettingsPanel"
panel.BackgroundColor3 = BODY
panel.Visible = false
panel.Parent = gui
panel:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = if panel.Visible then 6 else 0
end)
round(panel, 10)
local edge = Instance.new("UIStroke")
edge.Color = GOLD
edge.Thickness = 1.5
edge.Transparency = 0.3
edge.Parent = panel

local title = Instance.new("TextLabel")
title.Position = UDim2.fromOffset(14, 8)
title.Size = UDim2.new(1, -70, 0, 36)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = F.TITLE
title.TextSize = UiKit.fontSize(22)
title.TextColor3 = GOLD
title.Text = Strings.t("SETTINGS_TITLE")
title.Parent = panel

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -8, 0, 8)
close.Size = UDim2.fromOffset(44, 44)
close.BackgroundColor3 = ROW
close.TextColor3 = Color3.new(1, 1, 1)
close.Font = F.BOLD
close.TextSize = UiKit.fontSize(18)
close.Text = Strings.t("CLOSE")
close.Parent = panel
round(close, 8)

local list = Instance.new("ScrollingFrame")
list.Position = UDim2.fromOffset(10, 58)
list.Size = UDim2.new(1, -20, 1, -66)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.Selectable = false
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = panel
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 8)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function current(key: string): number | boolean
	return Settings.get(player, key, isPhone)
end

local function change(key: string, value: number | boolean)
	local cleanKey, cleanValue = Settings.clean(key, value)
	if not cleanKey or cleanValue == nil or cleanValue == current(cleanKey) then
		return
	end
	player:SetAttribute(Settings.ATTR .. cleanKey, cleanValue) -- shown now; the server's copy follows
	Remotes.get("Settings"):FireServer(cleanKey, cleanValue)
end

local function smallButton(parent: Instance, text: string, x: UDim2, width: number): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(1, 0.5)
	b.Position = x
	b.Size = UDim2.fromOffset(math.max(width, 44), 44)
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
local firstControl: GuiObject? = nil
local shownCount = 0
for order, def in Settings.DEFS do
	if not def.shown then
		continue
	end
	shownCount += 1
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -6, 0, 48)
	row.BackgroundColor3 = ROW
	row.Parent = list
	round(row, 8)
	local name = Instance.new("TextLabel")
	name.Position = UDim2.fromOffset(10, 0)
	name.Size = UDim2.new(1, if def.kind == "toggle" then -86 else -158, 1, 0)
	name.BackgroundTransparency = 1
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Font = F.BODY
	name.TextScaled = true
	name.TextTruncate = Enum.TextTruncate.AtEnd
	name.TextColor3 = P.TEXT
	name.Text = def.label
	name.Parent = row
	local nameLimit = Instance.new("UITextSizeConstraint")
	nameLimit.MaxTextSize = UiKit.fontSize(16)
	nameLimit.MinTextSize = 10
	nameLimit.Parent = name
	if def.kind == "toggle" then
		local toggle = smallButton(row, "", UDim2.new(1, -4, 0.5, 0), 72)
		if not firstControl then
			firstControl = toggle
		end
		local function refresh()
			local on = current(def.key) == true
			toggle.Text = if on then "On" else "Off"
			toggle.BackgroundColor3 = if on then P.GREEN else P.DISABLED
		end
		toggle.Activated:Connect(function()
			change(def.key, not (current(def.key) == true))
		end)
		table.insert(refreshers, refresh)
	else
		local plus = smallButton(row, "+", UDim2.new(1, -4, 0.5, 0), 44)
		local value = Instance.new("TextLabel")
		value.AnchorPoint = Vector2.new(1, 0.5)
		value.Position = UDim2.new(1, -50, 0.5, 0)
		value.Size = UDim2.fromOffset(48, 44)
		value.BackgroundTransparency = 1
		value.Font = Enum.Font.GothamBold
		value.TextSize = 16
		value.TextColor3 = GOLD
		value.Parent = row
		local minus = smallButton(row, "-", UDim2.new(1, -100, 0.5, 0), 44)
		if not firstControl then
			firstControl = minus
		end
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
	row.Size = UDim2.new(1, -6, 0, 48)
	row.BackgroundColor3 = ROW
	row.Parent = list
	round(row, 8)
	local box = Instance.new("TextBox")
	box.Name = "CodeBox"
	box.Position = UDim2.fromOffset(8, 4)
	box.Size = UDim2.new(1, -100, 1, -8)
	box.BackgroundColor3 = BODY
	box.TextColor3 = Color3.new(1, 1, 1)
	box.PlaceholderText = Strings.t("SETTINGS_CODE_PLACEHOLDER")
	box.PlaceholderColor3 = Color3.fromRGB(150, 155, 165)
	box.Font = Enum.Font.GothamMedium
	box.TextSize = 16
	box.Text = ""
	box.ClearTextOnFocus = false
	box.Parent = row
	round(box, 6)
	local redeem = smallButton(row, Strings.t("SETTINGS_REDEEM"), UDim2.new(1, -4, 0.5, 0), 84)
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
	shownCount += 1
end
UiKit.fit(panel, 360, 72 + 56 * shownCount)
UiKit.enforce(gui)
UiKit.focusOnOpen(panel, function(): GuiObject?
	return firstControl or close
end)
UiKit.closeOnB(panel)

local function refreshAll()
	for _, refresh in refreshers do
		refresh()
	end
end
refreshAll()

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if panel.Visible then
		refreshAll()
	end
end)
button.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)
close.Activated:Connect(function()
	panel.Visible = false
end)
player.AttributeChanged:Connect(function(attr: string)
	if string.sub(attr, 1, #Settings.ATTR) == Settings.ATTR and panel.Visible then
		refreshAll()
	end
end)

-- Other players' name tags (TitleService's TitleTag above the head).
local function applyNameplates()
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
end
player:GetAttributeChangedSignal(Settings.ATTR .. "showNameplates"):Connect(applyNameplates)
task.spawn(function()
	while true do
		applyNameplates()
		task.wait(1)
	end
end)
