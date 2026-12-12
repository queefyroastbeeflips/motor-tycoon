--!strict
-- Starter: the first minute. A short welcome card for a brand new player, and the
-- extra side chip stays out of the way until the first truck. Display only.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "StarterUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = playerGui

local GOLD = Color3.fromRGB(255, 205, 60)

local function text(
	parent: Instance,
	content: string,
	y: number,
	height: number,
	size: number
): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(16, y)
	label.Size = UDim2.new(1, -32, 0, height)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = size
	label.TextColor3 = Color3.fromRGB(240, 240, 240)
	label.TextWrapped = true
	label.Text = content
	label.Parent = parent
	return label
end

local function welcome(again: boolean?)
	local card = Instance.new("Frame")
	card.Name = "Welcome"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.55)
	card.Size = UDim2.fromOffset(420, 264)
	card.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
	card.BackgroundTransparency = 0.05
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = GOLD
	stroke.Thickness = 2
	stroke.Parent = card
	local scale = Instance.new("UIScale")
	scale.Parent = card

	-- Short phones: shrink the card so it never runs off the screen. The screen size reads as 1 x 1 for a moment at
	-- start, so follow it rather than reading it once.
	local camera = workspace.CurrentCamera
	if camera then
		local function fit()
			local view = camera.ViewportSize
			if view.X > 100 and view.Y > 100 then
				scale.Scale = math.min(1, (view.X - 24) / 420, (view.Y - 88) / 264)
			end
		end
		fit()
		local watching = camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
		card.Destroying:Connect(function()
			watching:Disconnect()
		end)
	end

	local title = text(card, if again then "HOW TO PLAY" else "WELCOME TO MOTOR TYCOON", 12, 30, 22)
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = GOLD
	text(card, "Turn junk into money, then into a bigger yard and better trucks.", 46, 40, 15)
	local steps: { string } = if again
		then {
			"1.  Take things apart, then sell at the Scrap Dealer",
			"2.  Claim your free pickup at the Starter Garage",
			"3.  Buy a torch, then build up your yard",
		}
		else {
			"1.  Strip a crate and follow the goals",
			"2.  Sell your scrap at the Local Scrap Dealer",
			"3.  Claim your free pickup at the Starter Garage",
		}
	for index, step in ipairs(steps) do
		local line = text(card, step, 70 + index * 24, 22, 15)
		line.TextXAlignment = Enum.TextXAlignment.Left
	end
	local inputHint = text(card, "", 170, 36, 13)
	inputHint.TextColor3 = Color3.fromRGB(180, 190, 205)

	local go = Instance.new("TextButton")
	go.Name = "Go"
	go.AnchorPoint = Vector2.new(0.5, 1)
	go.Position = UDim2.new(0.5, 0, 1, -12)
	go.Size = UDim2.fromOffset(220, 44)
	go.BackgroundColor3 = Color3.fromRGB(60, 150, 80)
	go.Font = Enum.Font.GothamBlack
	go.TextSize = 20
	go.TextColor3 = Color3.new(1, 1, 1)
	go.Text = if again then "GOT IT" else "LET'S GO"
	go.Parent = card
	Instance.new("UICorner").Parent = go

	local function close()
		if card.Parent then
			if GuiService.SelectedObject == go then
				GuiService.SelectedObject = nil
			end
			card:Destroy()
		end
	end
	go.Activated:Connect(close)
	-- Someone who just starts playing should not have it in the way.
	local goalChanged = player:GetAttributeChangedSignal("GoalIndex"):Connect(close)
	local function updateHint()
		local mode = UiKit.inputMode()
		inputHint.Text = if mode == "touch"
			then "Hold the on-screen prompt to strip scrap. Follow the yellow marker."
			else "Hold the button shown on the wreck. Follow the yellow marker."
		if mode == "gamepad" then
			GuiService.SelectedObject = go
		elseif GuiService.SelectedObject == go then
			GuiService.SelectedObject = nil
		end
	end
	local inputChanged = UserInputService.LastInputTypeChanged:Connect(updateHint)
	card.Destroying:Once(function()
		goalChanged:Disconnect()
		inputChanged:Disconnect()
	end)
	updateHint()
end

task.spawn(function()
	for _ = 1, 60 do
		local index = player:GetAttribute("GoalIndex")
		if index then
			if index == 1 then
				welcome()
			end
			return
		end
		task.wait(0.25)
	end
end)

-- "Explored 0/9" means nothing yet to someone who has not got a truck.
task.spawn(function()
	while true do
		local explore = playerGui:FindFirstChild("ExploreHud")
		if explore and explore:IsA("ScreenGui") then
			explore.Enabled = player:GetAttribute("NewDriver") ~= true
		end
		task.wait(1)
	end
end)

-- Keep the utility chips away from the touch driving controls.
task.spawn(function()
	while true do
		local camera = workspace.CurrentCamera
		local compact = UserInputService.TouchEnabled
			and camera ~= nil
			and camera.ViewportSize.Y < 500
		local hide = compact and player:GetAttribute("NewDriver") == true
		-- Behind the wheel a phone also drops the menus you would not open while driving, and the RUN button.
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		local driving = seat ~= nil and seat:IsA("VehicleSeat")
		local daily = playerGui:FindFirstChild("DailyChip")
		if daily and daily:IsA("ScreenGui") then
			daily.Enabled = not hide and not (compact and driving)
		end
		local sprint = playerGui:FindFirstChild("SprintUi")
		local run = sprint and sprint:FindFirstChild("RunButton")
		if run and run:IsA("GuiButton") then
			run.Visible = UserInputService.TouchEnabled and not driving
		end
		task.wait(0.5)
	end
end)

-- The first time someone sits behind a wheel: how to drive and how to get out.
local function driveHint()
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
		label.Position = UDim2.new(0.5, 0, 0, if mode == "touch" then 146 else 100)
		label.Text = if mode == "touch"
			then "Thumbstick drives and steers. Jump button gets you out."
			elseif mode == "gamepad" then "Triggers drive, left stick steers. A gets you out."
			else "W / S drive    A / D steer    Space gets you out"
	end
	local inputChanged = UserInputService.LastInputTypeChanged:Connect(updateHint)
	label.Destroying:Once(function()
		inputChanged:Disconnect()
	end)
	updateHint()
	task.delay(9, function()
		label:Destroy()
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
			driveHint()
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
