--!strict
-- Report / block menu (C62). Server side is ModerationService (flag moderation): it sets the player attribute
-- ModerationOn, so this stays hidden while the flag is off. Report needs a fixed reason and a confirm step.
-- All limits are enforced on the server; this only fires the remote. Roblox's own report menu is still the main channel.
local Players = game:GetService("Players")

local Remotes =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Remotes"))
local Moderation = require(game:GetService("ReplicatedStorage").Shared.Config.Moderation)
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local P = UiKit.PALETTE

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local remote = Remotes.get("ModerationAction")

local gui = Instance.new("ScreenGui")
gui.Name = "ReportMenu"
gui.ResetOnSpawn = false
gui.DisplayOrder = 18
gui.Enabled = false
gui.Parent = playerGui

local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(360, 380)
card.BackgroundColor3 = P.INK
card.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = card
UiKit.fit(card, 360, 380)
UiKit.enforce(gui)

local function button(parent: Instance, text: string, w: number, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(w, 44)
	b.BackgroundColor3 = color
	b.TextColor3 = P.INK
	b.Font = UiKit.FONTS.BODY
	b.TextSize = 18
	b.Text = text
	b.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	UiKit.wireFeedback(b)
	return b
end

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(12, 8)
title.Size = UDim2.new(1, -24, 0, 30)
title.Font = UiKit.FONTS.BODY
title.TextSize = 22
title.TextColor3 = P.GOLD
title.Text = Strings.t("REPORT_TITLE")
title.Parent = card

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(8, 44)
list.Size = UDim2.new(1, -16, 1, -108)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 4
list.Parent = card
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.Parent = list

local close = button(card, Strings.t("REPORT_CLOSE"), 140, P.GOLD)
close.AnchorPoint = Vector2.new(0.5, 1)
close.Position = UDim2.new(0.5, 0, 1, -10)

local REASON_KEYS = {
	scam = Strings.t("REPORT_scam"),
	harassment = Strings.t("REPORT_harassment"),
	griefing = Strings.t("REPORT_griefing"),
	cheating = Strings.t("REPORT_cheating"),
	other = Strings.t("REPORT_other"),
}
local confirmFor: { userId: number, name: string }? = nil
local render: () -> ()

local function blockedSet(): { [number]: boolean }
	local set: { [number]: boolean } = {}
	local raw = player:GetAttribute("BlockedIds")
	if typeof(raw) == "string" then
		for id in string.gmatch(raw, "%d+") do
			set[tonumber(id) :: number] = true
		end
	end
	return set
end

function render()
	for _, child in list:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	local pending = confirmFor
	if pending then
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, -8, 0, 40)
		label.TextWrapped = true
		label.Font = UiKit.FONTS.BODY
		label.TextSize = 16
		label.TextColor3 = P.TEXT
		label.Text = Strings.fmt("REPORT_CONFIRM", pending.name)
		label.Parent = list
		for _, reason in Moderation.REASONS do
			local b = button(list, REASON_KEYS[reason] or reason, 300, P.GOLD)
			b.Activated:Connect(function()
				remote:FireServer("report", pending.userId, reason)
				confirmFor = nil
				render()
			end)
		end
		local no = button(list, Strings.t("REPORT_NO"), 300, P.TEXT)
		no.Activated:Connect(function()
			confirmFor = nil
			render()
		end)
		return
	end
	local blocked = blockedSet()
	local shown = 0
	for _, other in Players:GetPlayers() do
		if other ~= player then
			shown += 1
			local row = Instance.new("Frame")
			row.BackgroundTransparency = 1
			row.Size = UDim2.new(1, -8, 0, 44)
			row.Parent = list
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Size = UDim2.new(1, -170, 1, 0)
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Font = UiKit.FONTS.BODY
			name.TextSize = 16
			name.TextColor3 = P.TEXT
			name.TextTruncate = Enum.TextTruncate.AtEnd
			name.Text = other.DisplayName
			name.Parent = row
			local rep = button(row, Strings.t("REPORT_REPORT"), 76, P.GOLD)
			rep.Position = UDim2.new(1, -164, 0, 0)
			rep.Activated:Connect(function()
				confirmFor = { userId = other.UserId, name = other.DisplayName }
				render()
			end)
			local isBlocked = blocked[other.UserId] == true
			local blk = button(
				row,
				Strings.t(if isBlocked then "REPORT_UNBLOCK" else "REPORT_BLOCK"),
				82,
				P.TEXT
			)
			blk.Position = UDim2.new(1, -82, 0, 0)
			blk.Activated:Connect(function()
				remote:FireServer(if isBlocked then "unblock" else "block", other.UserId)
			end)
		end
	end
	if shown == 0 then
		local none = Instance.new("TextLabel")
		none.BackgroundTransparency = 1
		none.Size = UDim2.new(1, -8, 0, 40)
		none.Font = UiKit.FONTS.BODY
		none.TextSize = 16
		none.TextColor3 = P.TEXT
		none.Text = Strings.t("REPORT_NONE")
		none.Parent = list
	end
end

close.Activated:Connect(function()
	gui.Enabled = false
	confirmFor = nil
end)

-- Small opener, only while the server says moderation is on.
local openGui = Instance.new("ScreenGui")
openGui.Name = "ReportOpen"
openGui.ResetOnSpawn = false
openGui.DisplayOrder = 5
openGui.Enabled = false
openGui.Parent = playerGui
local open = button(openGui, Strings.t("REPORT_OPEN"), 80, P.TEXT)
open.Size = UDim2.fromOffset(80, 44)
open.AnchorPoint = Vector2.new(1, 1)
open.Position = UDim2.new(1, -8, 1, -8)
open.Activated:Connect(function()
	confirmFor = nil
	render()
	gui.Enabled = true
	UiKit.focusOnOpen(card, function()
		return close
	end)
	UiKit.closeOnB(card)
end)

local function refreshOpener()
	openGui.Enabled = player:GetAttribute("ModerationOn") == true
end
player:GetAttributeChangedSignal("ModerationOn"):Connect(refreshOpener)
player:GetAttributeChangedSignal("BlockedIds"):Connect(function()
	if gui.Enabled then
		render()
	end
end)
Players.PlayerAdded:Connect(function()
	if gui.Enabled then
		render()
	end
end)
Players.PlayerRemoving:Connect(function()
	task.defer(function()
		if gui.Enabled then
			render()
		end
	end)
end)
refreshOpener()
