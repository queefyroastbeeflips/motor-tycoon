--!strict
-- Headlights and dust (docs/LAUNCH_SPECS.md L3). Draws two headlight beams on every player vehicle whose `Lights`
-- attribute is true (the server decides, LightsService), and lets the driver switch their own: L on PC, ButtonY on a
-- controller, a Lights button on phones (only in the driver's seat). Also sprays dust or mud behind your own truck
-- when driving fast on soft ground (off with the "Low graphics" setting). Display only.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Headlights = require(Shared:WaitForChild("Config"):WaitForChild("Headlights"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local LAMP_TAG = "MotorHeadlight" -- client-side markers, so beams are made once per vehicle

local function beamColor(): Color3
	return UiKit.PALETTE.TEXT
end

local function dustColor(kind: string): Color3
	local pal = UiKit.PALETTE
	return if kind == "mud" then pal.AMBER else pal.WARN_TEXT
end

local function isVehicle(m: Instance): boolean
	return m:IsA("Model")
		and m:GetAttribute("VehicleType") ~= nil
		and m:GetAttribute("VehicleType") ~= "UtilityTrailer"
		and typeof(m:GetAttribute("OwnerUserId")) == "number"
end

-- Two lamps at the front corners of the chassis (the front is the chassis' look direction, as the seat faces).
local function lampsFor(model: Model): { Light }
	local body = model.PrimaryPart
	if not body then
		return {}
	end
	local found: { Light } = {}
	for _, d in body:GetChildren() do
		if d:IsA("Attachment") and CollectionService:HasTag(d, LAMP_TAG) then
			for _, l in d:GetChildren() do
				if l:IsA("Light") then
					table.insert(found, l)
				end
			end
		end
	end
	if #found > 0 then
		return found
	end
	for _, side in { -1, 1 } do
		local a = Instance.new("Attachment")
		a.Name = "Headlight"
		a.Position = Vector3.new(side * body.Size.X * 0.35, 0, -body.Size.Z / 2)
		CollectionService:AddTag(a, LAMP_TAG)
		local beam = beamColor()
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Range = Headlights.RANGE
		spot.Angle = Headlights.ANGLE
		spot.Brightness = Headlights.BRIGHTNESS
		spot.Color = beam
		spot.Shadows = false
		spot.Enabled = false
		spot.Parent = a
		local glow = Instance.new("PointLight")
		glow.Range = 4
		glow.Brightness = 2
		glow.Color = beam
		glow.Enabled = false
		glow.Parent = a
		a.Parent = body
		table.insert(found, spot)
		table.insert(found, glow)
	end
	return found
end

local function apply(model: Model)
	local on = model:GetAttribute("Lights") == true
	if not on and not model.PrimaryPart then
		return
	end
	for _, light in lampsFor(model) do
		light.Enabled = on
	end
end

local watched: { [Model]: boolean } = {}
local function watch(inst: Instance)
	if not isVehicle(inst) or watched[inst :: Model] then
		return
	end
	local model = inst :: Model
	watched[model] = true
	model:GetAttributeChangedSignal("Lights"):Connect(function()
		apply(model)
	end)
	model.Destroying:Connect(function()
		watched[model] = nil
	end)
	apply(model)
end
Workspace.ChildAdded:Connect(function(child)
	task.defer(watch, child) -- attributes are set right after the model is parented
end)
for _, child in Workspace:GetChildren() do
	watch(child)
end
-- A vehicle's attributes can arrive after it does: look again now and then.
task.spawn(function()
	while true do
		task.wait(3)
		for _, child in Workspace:GetChildren() do
			watch(child)
		end
	end
end)

-- Driver input ----------------------------------------------------------------------------------------------
local function myDrivenVehicle(): Model?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or not seat:IsA("VehicleSeat") then
		return nil
	end
	local model = seat:FindFirstAncestorOfClass("Model")
	while model and not isVehicle(model) do
		model = model:FindFirstAncestorOfClass("Model")
	end
	if model and model:GetAttribute("OwnerUserId") == player.UserId then
		return model
	end
	return nil
end

local function toggle()
	if ReplicatedStorage:GetAttribute("HeadlightsActive") ~= true then
		return
	end
	local model = myDrivenVehicle()
	if model then
		Remotes.get("Lights"):FireServer(not (model:GetAttribute("Lights") == true))
	end
end

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.L or input.KeyCode == Enum.KeyCode.ButtonY then
		toggle()
	elseif input.KeyCode == Enum.KeyCode.H or input.KeyCode == Enum.KeyCode.ButtonX then
		-- Horn (LAUNCH_SPECS L3): the server plays it for everyone near; only while it has a horn sound.
		if ReplicatedStorage:GetAttribute("HornActive") == true and myDrivenVehicle() then
			Remotes.get("Horn"):FireServer()
		end
	end
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Headlights"
gui.ResetOnSpawn = false
gui.Parent = playerGui
local button = Instance.new("TextButton")
button.Name = "LightsButton"
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -30, 1, -230) -- above the RUN button (Sprint, y -170)
button.Size = UDim2.fromOffset(64, 44)
button.BackgroundColor3 = UiKit.PALETTE.INK
button.BackgroundTransparency = 0.25
button.TextColor3 = UiKit.PALETTE.TEXT
button.Font = UiKit.FONTS.BOLD
button.TextSize = math.clamp(UiKit.fontSize(15), UiKit.MIN_BODY_TEXT, 18)
button.TextWrapped = true
button.TextTruncate = Enum.TextTruncate.AtEnd
button.Text = Strings.t("HEADLIGHTS_BTN")
button.Visible = false
button.Parent = gui
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 10)
round.Parent = button
local buttonStroke = Instance.new("UIStroke")
buttonStroke.Thickness = 2
buttonStroke.Transparency = 0.15
buttonStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
buttonStroke.Color = UiKit.PALETTE.GOLD
buttonStroke.Parent = button
UiKit.wireFeedback(button, "toggle")
button.Activated:Connect(toggle)
local horn = button:Clone()
horn.Name = "HornButton"
horn.Text = Strings.t("HORN_BTN")
horn.Position = UDim2.new(1, -100, 1, -230) -- left of Lights
horn.Parent = gui
local hornStroke = horn:FindFirstChildOfClass("UIStroke") :: UIStroke
UiKit.wireFeedback(horn, "click")
horn.Activated:Connect(function()
	if myDrivenVehicle() then
		Remotes.get("Horn"):FireServer()
	end
end)

local function applyPalette()
	local pal = UiKit.PALETTE
	local model = myDrivenVehicle()
	local lightsOn = model ~= nil and model:GetAttribute("Lights") == true
	button.BackgroundColor3 = if lightsOn then pal.ROW_ACTIVE else pal.INK
	button.TextColor3 = pal.TEXT
	buttonStroke.Color = pal.GOLD
	horn.BackgroundColor3 = pal.INK
	horn.TextColor3 = pal.TEXT
	if hornStroke then
		hornStroke.Color = pal.GOLD
	end
	local beam = beamColor()
	for _, attach in CollectionService:GetTagged(LAMP_TAG) do
		for _, child in attach:GetChildren() do
			if child:IsA("Light") then
				child.Color = beam
			end
		end
	end
end

local function layoutTouchButtons()
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local compactTouch = UserInputService.TouchEnabled and viewport.Y < 500
	local minText = UiKit.MIN_BODY_TEXT
	local textPx = math.clamp(UiKit.fontSize(15), minText, 21)
	local btnW = math.clamp(math.floor(64 * (0.65 + 0.35 * scale) + 0.5), 64, 74)
	local btnH = math.clamp(math.floor(44 * (0.75 + 0.25 * scale) + 0.5), 44, 48)
	button.Size = UDim2.fromOffset(btnW, btnH)
	horn.Size = UDim2.fromOffset(btnW, btnH)
	button.TextSize = textPx
	horn.TextSize = textPx
	if compactTouch then
		-- Clear both bottom-right vehicle gas/jump thumb controls (y >= -148) and top-right HUD boards.
		button.Position = UDim2.new(1, -16, 1, -160)
		horn.Position = UDim2.new(1, -(16 + btnW + 8), 1, -160)
	else
		local runPx = math.clamp(math.floor(64 * (0.75 + 0.25 * scale) + 0.5), 64, 70)
		local bottomY = -(170 + runPx + 8)
		button.Position = UDim2.new(1, -24, 1, bottomY)
		horn.Position = UDim2.new(1, -(24 + btnW + 8), 1, bottomY)
	end
end

do
	local sizeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if sizeConn then
			sizeConn:Disconnect()
			sizeConn = nil
		end
		if camera then
			sizeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layoutTouchButtons)
		end
		layoutTouchButtons()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
	GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(layoutTouchButtons)
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)
UiKit.enforce(gui)

-- Dust behind your own truck -------------------------------------------------------------------------------
local dust: ParticleEmitter? = nil
local function emitterFor(model: Model): ParticleEmitter?
	local body = model.PrimaryPart
	if not body then
		return nil
	end
	local existing = body:FindFirstChild("TruckDust")
	if existing then
		local e = existing:FindFirstChildOfClass("ParticleEmitter")
		if e then
			return e
		end
	end
	local a = Instance.new("Attachment")
	a.Name = "TruckDust"
	a.Position = Vector3.new(0, -body.Size.Y / 2, body.Size.Z / 2)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Speed = NumberRange.new(4, 8)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
	e.Transparency =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.EmissionDirection = Enum.NormalId.Back
	e.LightInfluence = 1
	e.Parent = a
	a.Parent = body
	return e
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

while true do
	task.wait(0.25)
	local model = myDrivenVehicle()
	button.Visible = model ~= nil
		and UserInputService.TouchEnabled
		and ReplicatedStorage:GetAttribute("HeadlightsActive") == true
	horn.Visible = model ~= nil
		and UserInputService.TouchEnabled
		and ReplicatedStorage:GetAttribute("HornActive") == true
	button.BackgroundColor3 = if model ~= nil and model:GetAttribute("Lights") == true
		then UiKit.PALETTE.ROW_ACTIVE
		else UiKit.PALETTE.INK
	if dust and (not model or not dust:IsDescendantOf(model)) then
		dust.Rate = 0
		dust = nil
	end
	if not model or Settings.get(player, "lowGraphics") == true then
		if dust then
			dust.Rate = 0
		end
		continue
	end
	local body = model.PrimaryPart
	if not body then
		continue
	end
	params.FilterDescendantsInstances = { model, player.Character :: Instance }
	local hit = Workspace:Raycast(body.Position, Vector3.new(0, -(body.Size.Y / 2 + 4), 0), params)
	local kind = if hit
		then Headlights.dustKind(hit.Material.Name, body.AssemblyLinearVelocity.Magnitude)
		else nil
	dust = dust or emitterFor(model)
	if dust then
		dust.Rate = if kind then 40 else 0
		if kind then
			dust.Color = ColorSequence.new(dustColor(kind))
		end
	end
end
