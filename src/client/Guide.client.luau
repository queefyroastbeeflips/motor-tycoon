--!strict
-- Goal marker: shows where the current objective is and how far. Off screen it sits at the edge, on the side to turn
-- to. Display only; GuideService picks the place.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local HIDE_WITHIN = 14 -- studs: close enough that the thing itself and its prompt are visible
local HIDE_YARD = 34
local HIDE_MACHINE = 22 -- a conveyor's prompt reaches this far from its middle
local MARGIN_X, MARGIN_TOP, MARGIN_BOTTOM = 80, 190, 150 -- top: clear of the goal banner

local gui = Instance.new("ScreenGui")
gui.Name = "GuideUi"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -1 -- under every panel and button
gui.Parent = player:WaitForChild("PlayerGui")

local marker = Instance.new("TextLabel")
marker.AnchorPoint = Vector2.new(0.5, 0.5)
marker.Size = UDim2.fromOffset(150, 50)
marker.BackgroundColor3 = Color3.fromRGB(240, 190, 40)
marker.BackgroundTransparency = 0.1
marker.TextColor3 = Color3.fromRGB(20, 20, 20)
marker.Font = Enum.Font.GothamBold
marker.TextScaled = true
marker.Visible = false
marker.Parent = gui
local markerLimit = Instance.new("UITextSizeConstraint")
markerLimit.MaxTextSize = 14
markerLimit.MinTextSize = 10
markerLimit.Parent = marker
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = marker

-- Once, for a brand new player: turn the camera from the shop wall in front of the spawn towards the first crate.
task.spawn(function()
	for _ = 1, 40 do
		task.wait(0.25)
		local target = player:GetAttribute("GuideTarget")
		local camera = workspace.CurrentCamera
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if typeof(target) == "Vector3" and camera and root and root:IsA("BasePart") then
			if player:GetAttribute("GuideName") == "Crate" then
				local flat = (target - root.Position) * Vector3.new(1, 0, 1)
				if flat.Magnitude > 1 then
					local back = root.Position - flat.Unit * 16 + Vector3.new(0, 8, 0)
					camera.CFrame = CFrame.lookAt(back, root.Position + Vector3.new(0, 2, 0))
				end
			end
			return
		end
	end
end)

-- Until the first truck is collected, the garage shows only "Get your truck" (on this screen only).
task.spawn(function()
	while true do
		local field = workspace:FindFirstChild("WestfieldStarterField")
		local garage = field and field:FindFirstChild("StarterGarage")
		if garage then
			local show = player:GetAttribute("NewDriver") ~= true
			for _, name in { "SwapPrompt", "PartsPrompt" } do
				local prompt = garage:FindFirstChild(name)
				if prompt and prompt:IsA("ProximityPrompt") then
					prompt.Enabled = show
				end
			end
		end
		task.wait(1)
	end
end)

-- A bobbing arrow over the goal itself, so the exact crate or stand is obvious up close.
local spot = Instance.new("Part")
spot.Name = "GuideSpot"
spot.Anchored = true
spot.CanCollide = false
spot.CanQuery = false
spot.CanTouch = false
spot.Transparency = 1
spot.Size = Vector3.new(1, 1, 1)
spot.Parent = workspace

local beacon = Instance.new("BillboardGui")
beacon.Size = UDim2.fromOffset(60, 60)
beacon.AlwaysOnTop = true
beacon.MaxDistance = 90
beacon.Enabled = false
beacon.Parent = spot

local pointer = Instance.new("TextLabel")
pointer.BackgroundTransparency = 1
pointer.Size = UDim2.fromScale(1, 1)
pointer.Font = Enum.Font.GothamBlack
pointer.TextSize = 52
pointer.TextColor3 = Color3.fromRGB(255, 205, 60)
pointer.TextStrokeTransparency = 0
pointer.Text = "\u{25BC}"
pointer.Parent = beacon

RunService.RenderStepped:Connect(function()
	local goal = player:GetAttribute("GuideTarget")
	local goalName = player:GetAttribute("GuideName")
	local shown = typeof(goal) == "Vector3" and goalName ~= "Your yard"
	beacon.Enabled = shown
	if shown then
		-- Stands are taller than crates; both carry a name tag the arrow has to clear.
		local lift = if goalName == "Crate" or goalName == "Car wreck" then 8 else 9
		spot.Position = (goal :: Vector3) + Vector3.new(0, lift + math.sin(os.clock() * 4) * 0.6, 0)
	end
end)

RunService.RenderStepped:Connect(function()
	local target = player:GetAttribute("GuideTarget")
	local name = player:GetAttribute("GuideName")
	local camera = workspace.CurrentCamera
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if
		typeof(target) ~= "Vector3"
		or typeof(name) ~= "string"
		or not camera
		or not root
		or not root:IsA("BasePart")
	then
		marker.Visible = false
		return
	end
	local distance = ((target - root.Position) * Vector3.new(1, 0, 1)).Magnitude
	-- A yard is wide: once inside it the marker is in the way of placing.
	local near = if name == "Your yard"
		then HIDE_YARD
		elseif name == "Your machine" then HIDE_MACHINE
		else HIDE_WITHIN
	if distance < near then
		marker.Visible = false
		return
	end
	local size = camera.ViewportSize
	local point = camera:WorldToViewportPoint(target + Vector3.new(0, 9, 0))
	local x, y = point.X, point.Y
	local arrow = "\u{25BC}"
	if point.Z <= 0 or x < MARGIN_X or x > size.X - MARGIN_X then
		-- Behind or beside the view: sit on the side to turn towards.
		local offset = camera.CFrame:PointToObjectSpace(target)
		local right = offset.X >= 0
		x = if right then size.X - MARGIN_X else MARGIN_X
		y = size.Y * 0.36 -- between the goal banner and the side chips
		arrow = if right then "\u{25BA}" else "\u{25C4}"
	end
	local short = size.Y < 500
	marker.Size = if short then UDim2.fromOffset(112, 38) else UDim2.fromOffset(128, 42)
	marker.TextSize = if short then 13 else 14
	if short then
		-- Phones: the banner is at the top, the carry line and thumbstick at the bottom.
		y = math.clamp(y, size.Y * 0.42, size.Y * 0.66)
	else
		y = math.clamp(y, MARGIN_TOP, math.max(MARGIN_TOP, size.Y - MARGIN_BOTTOM))
	end
	marker.Position = UDim2.fromOffset(x, y)
	marker.Text = string.format("%s\n%d m %s", name, math.floor(distance * 0.28 + 0.5), arrow)
	marker.Visible = true
end)
