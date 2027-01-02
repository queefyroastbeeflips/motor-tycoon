--!strict
-- TruckHelp button (docs/LAUNCH_SPECS.md L9): one small button beside the Stats button. It reads "Bring truck", or
-- "Flip truck" while your own truck is tipped over and you are near it. Display only: the server decides everything
-- (TruckHelpService) and says why when it refuses.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local TruckHelp = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("TruckHelp")
)
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "TruckHelp"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.Parent = playerGui

local button = Instance.new("TextButton")
button.Name = "TruckHelpButton"
button.Position = UDim2.fromOffset(130, 240) -- beside the Stats button (12, 240, 110 wide), not on top of it
button.Size = UDim2.fromOffset(130, 44) -- 44 px minimum touch target (bible 26.2)
button.BackgroundColor3 = UiKit.PALETTE.INK
button.BackgroundTransparency = 0.08
button.TextColor3 = UiKit.PALETTE.TEXT
button.Font = UiKit.FONTS.BOLD
button.TextWrapped = true
button.TextTruncate = Enum.TextTruncate.AtEnd
button.TextSize = math.clamp(UiKit.fontSize(15), UiKit.MIN_BODY_TEXT, 19)
button.Text = Strings.t("TRUCK_BRING")
button.Parent = gui
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
textLimit.MaxTextSize = math.clamp(UiKit.fontSize(15), UiKit.MIN_BODY_TEXT, 19)
textLimit.Parent = button
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = button
-- Short screens: Stats moves up to y 100, so this follows it while scaling cleanly with PreferredTextSize.
local function applyLayout()
	local camera = Workspace.CurrentCamera
	local short = camera ~= nil and camera.ViewportSize.Y < 500
	local textPx = math.clamp(UiKit.fontSize(15), UiKit.MIN_BODY_TEXT, 19)
	local btnW = math.clamp(math.floor(130 * math.min(UiKit.textScale(), 1.14) + 0.5), 130, 148)
	local btnH = if UiKit.textScale() > 1 then math.max(44, textPx * 2 + 8) else 44
	textLimit.MinTextSize = UiKit.MIN_BODY_TEXT
	textLimit.MaxTextSize = textPx
	button.TextSize = textPx
	button.Size = UDim2.fromOffset(btnW, btnH)
	button.Position = UDim2.fromOffset(130, if short then 100 else 240)
end
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if camera then
			camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(applyLayout)
		end
		applyLayout()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyLayout)
local edge = Instance.new("UIStroke")
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Color = UiKit.PALETTE.GOLD
edge.Thickness = 1.5
edge.Parent = button
UiKit.wireFeedback(button, "click")
UiKit.enforce(gui)

local function applyPalette()
	local pal = UiKit.PALETTE
	button.BackgroundColor3 = pal.INK
	button.TextColor3 = pal.TEXT
	edge.Color = pal.GOLD
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

gui:GetPropertyChangedSignal("Enabled"):Connect(function()
	if not gui.Enabled and GuiService.SelectedObject == button then
		GuiService.SelectedObject = nil
	end
end)

local mode = "recall"

local function ownTruck(): Model?
	for _, child in Workspace:GetChildren() do
		if
			child:IsA("Model")
			and child:GetAttribute("OwnerUserId") == player.UserId
			and child:GetAttribute("VehicleType") ~= nil
			and child.PrimaryPart
		then
			return child
		end
	end
	return nil
end

local function update()
	gui.Enabled = ReplicatedStorage:GetAttribute("TruckHelpActive") == true
	local truck = ownTruck()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local chassis = truck and truck.PrimaryPart
	local tipped = chassis ~= nil
		and root ~= nil
		and root:IsA("BasePart")
		and TruckHelp.isTipped(chassis.CFrame.UpVector.Y)
		and (root.Position - chassis.Position).Magnitude <= TruckHelp.FLIP_RANGE
	mode = if tipped then "flip" else "recall"
	button.Text = if tipped then Strings.t("TRUCK_FLIP") else Strings.t("TRUCK_BRING")
end

button.Activated:Connect(function()
	Remotes.get("TruckHelp"):FireServer(mode)
end)

task.spawn(function()
	while true do
		update()
		task.wait(0.5)
	end
end)
