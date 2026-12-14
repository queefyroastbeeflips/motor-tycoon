--!strict
-- Starter: the first minute. A short welcome card for a brand new player, and the
-- extra side chip stays out of the way until the first truck. Display only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local DriveHudLayout = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("DriveHudLayout")
)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "StarterUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui

local GOLD = UiTheme.COLOR.Amber

local function text(parent: Instance, content: string, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = UiTheme.FONT.Body
	label.TextSize = size
	label.TextColor3 = UiTheme.COLOR.TextPrimary
	label.TextWrapped = true
	label.Text = content
	UiTheme.markStyled(label)
	label.Parent = parent
	return label
end

local function welcome(again: boolean?)
	local card = Instance.new("Frame")
	card.Name = "Welcome"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.53)
	card.Size = UDim2.fromScale(0.92, 0.88)
	card.Visible = false
	UiTheme.stylePanel(card, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.04 })
	card.Parent = gui
	local cardLimit = Instance.new("UISizeConstraint")
	cardLimit.MaxSize = Vector2.new(440, 296)
	cardLimit.Parent = card
	local title = text(card, if again then "HOW TO PLAY" else "WELCOME TO MOTOR TYCOON", 22)
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -32, 0, 36)
	title.TextScaled = true
	title.Font = UiTheme.FONT.Display
	title.TextColor3 = GOLD
	local titleLimit = Instance.new("UITextSizeConstraint")
	titleLimit.MaxTextSize = 21
	titleLimit.Parent = title
	local body = Instance.new("ScrollingFrame")
	body.Position = UDim2.fromOffset(14, 50)
	body.Size = UDim2.new(1, -28, 1, -108)
	body.BackgroundTransparency = 1
	body.Active = true
	body.ScrollingDirection = Enum.ScrollingDirection.Y
	body.ScrollBarThickness = 4
	body.CanvasSize = UDim2.fromOffset(0, 0)
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = body
	local function bodyLine(order: number, content: string, size: number): TextLabel
		local label = text(body, content, math.round(size * UiKit.textScale()))
		label.Size = UDim2.new(1, -8, 0, 0)
		label.AutomaticSize = Enum.AutomaticSize.Y
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.LayoutOrder = order
		return label
	end
	bodyLine(0, "Turn junk into money, then into a bigger yard and better trucks.", 15)
	local steps: { string } = if again
		then {
			"1.  Take things apart, then sell at the Scrap Dealer",
			"2.  Claim your free pickup at the Starter Garage",
			"3.  Park beside a Car Wreck. Step out and hold Dismantle.",
			"4.  Drive the loaded pickup to the Scrap Dealer. Park, step out, and hold Sell all.",
		}
		else {
			"1.  Strip a crate and follow the goals",
			"2.  Sell your scrap at the Local Scrap Dealer",
			"3.  Claim your free pickup at the Starter Garage",
		}
	for index, step in ipairs(steps) do
		bodyLine(index, step, 15)
	end
	local inputHint = bodyLine(#steps + 1, "", 13)
	inputHint.TextColor3 = Color3.fromRGB(180, 190, 205)

	local go = Instance.new("TextButton")
	go.Name = "Go"
	go.AnchorPoint = Vector2.new(0.5, 1)
	go.Position = UDim2.new(0.5, 0, 1, -12)
	go.Size = UDim2.new(0.6, 0, 0, 44)
	go.TextSize = 18
	go.Text = if again then "GOT IT" else "LET'S GO"
	UiTheme.styleButton(go, "primary")
	go.Font = UiTheme.FONT.Display
	go.Parent = card

	local function close()
		if card.Parent then
			if GuiService.SelectedObject == go then
				GuiService.SelectedObject = nil
			end
			card:Destroy()
		end
	end
	go.Activated:Connect(close)
	UiKit.closeOnB(card)
	UiKit.focusOnOpen(card, function()
		return go
	end)
	card:GetPropertyChangedSignal("Visible"):Connect(function()
		if not card.Visible then
			close()
		end
	end)
	-- Someone who just starts playing should not have it in the way.
	local goalChanged = player:GetAttributeChangedSignal("GoalIndex"):Connect(close)
	local function updateHint()
		local mode = UiKit.inputMode()
		inputHint.Text = if again
			then (if mode == "keyboard"
				then "Use B or the Menu to bring back your truck."
				else "Use the Menu to bring back your truck.")
			elseif
				mode == "touch"
			then "Hold the on-screen prompt to strip scrap. Follow the yellow marker."
			else "Hold the button shown on the wreck. Follow the yellow marker."
	end
	local inputChanged = UserInputService.LastInputTypeChanged:Connect(updateHint)
	card.Destroying:Once(function()
		goalChanged:Disconnect()
		inputChanged:Disconnect()
	end)
	updateHint()
	card.Visible = true
end

local welcomed = false
local function maybeWelcome()
	local index = player:GetAttribute("GoalIndex")
	if welcomed or not index or player:GetAttribute("SaveStatus") ~= "ready" then
		return
	end
	if index ~= 1 then
		welcomed = true
	elseif not playerGui:FindFirstChild("LoadingScreen") then
		welcomed = true
		if not gui:FindFirstChild("Welcome") then
			welcome()
		end
	end
end
player:GetAttributeChangedSignal("GoalIndex"):Connect(maybeWelcome)
player:GetAttributeChangedSignal("SaveStatus"):Connect(maybeWelcome)
playerGui.ChildRemoved:Connect(function(child)
	if child.Name == "LoadingScreen" then
		maybeWelcome()
	end
end)
maybeWelcome()

-- The first time someone sits behind a wheel: how to drive and how to get out.
local function driveHint(humanoid: Humanoid)
	local label = Instance.new("TextLabel")
	label.Name = "DriveHint"
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 100)
	label.Size = UDim2.new(0.84, 0, 0, 44)
	label.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
	label.BackgroundTransparency = 0.15
	label.Font = Enum.Font.GothamBold
	label.TextSize = 15
	label.TextColor3 = GOLD
	label.TextWrapped = true
	label.Parent = gui
	Instance.new("UICorner").Parent = label
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(440, 44)
	limit.Parent = label
	local function updateHint()
		local mode = UiKit.inputMode()
		local height = gui.AbsoluteSize.Y
		local short = mode == "touch" and height > 0 and height < DriveHudLayout.SHORT_HEIGHT
		label.Visible = not short
		player:SetAttribute(
			"ShortDriveHint",
			if short then "Thumbstick drives. Slow down to use Exit truck." else nil
		)
		label.Position = UDim2.new(0.5, 0, 0, if mode == "touch" then 146 else 100)
		label.Text = if mode == "touch"
			then "Thumbstick drives and steers. Slow down to use Exit truck."
			elseif mode == "gamepad" then "Triggers drive, left stick steers. A gets you out."
			else "W / S drive    A / D steer    Space gets you out"
	end
	local inputChanged = UserInputService.LastInputTypeChanged:Connect(updateHint)
	local resized = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateHint)
	local seatChanged = humanoid.Seated:Connect(function(active)
		if not active then
			label:Destroy()
		end
	end)
	label.Destroying:Once(function()
		inputChanged:Disconnect()
		resized:Disconnect()
		seatChanged:Disconnect()
		player:SetAttribute("ShortDriveHint", nil)
	end)
	updateHint()
	task.delay(9, function()
		if label.Parent then
			label:Destroy()
		end
	end)
end

local hinted = false
local function watchSeat(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 15)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Seated:Connect(function(active: boolean, seat: BasePart?)
		if active and not hinted and seat and seat:IsA("VehicleSeat") then
			hinted = true
			driveHint(humanoid)
		end
	end)
end
player.CharacterAdded:Connect(watchSeat)
if player.Character then
	task.spawn(watchSeat, player.Character)
end

-- The menu can bring the instructions back at any time.
local help = Instance.new("TextButton")
help.Name = "HelpButton"
help.Size = UDim2.fromOffset(84, 44)
help.BackgroundColor3 = Color3.fromRGB(45, 60, 95)
help.Font = Enum.Font.GothamBlack
help.TextSize = 15
help.TextColor3 = Color3.new(1, 1, 1)
help.Text = "How to play"
help.Parent = gui
Instance.new("UICorner").Parent = help
help.Activated:Connect(function()
	local open = gui:FindFirstChild("Welcome")
	if open then
		open:Destroy()
	else
		welcome(true)
	end
end)
