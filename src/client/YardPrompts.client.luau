--!strict
-- The Yard Office has up to five prompts and the Starter Garage three. Stacked around the building they run off a
-- short phone screen and under the top button row, the RUN button or the thumbstick. So on phones, while they are
-- shown, they are pinned to fixed places on the screen (two columns under the button row), wherever the camera
-- looks. The carry line and the "Explored" chip would cover them, so both hide meanwhile.
-- Local change only: UIOffset set here does not replicate. In UIOffset a negative Y is lower on the screen.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

-- { column, row }, keyed by building name then prompt name. Column 0 is left, 1 is right.
local SPOTS: { [string]: { [string]: Vector2 } } = {
	YardOffice = {
		ProximityPrompt = Vector2.new(0, 0), -- "Go to my yard"
		ExpandPrompt = Vector2.new(1, 0),
		VisitPrompt = Vector2.new(0, 1),
		VisitToggle = Vector2.new(1, 1),
		AccessPrompt = Vector2.new(0.5, 2),
	},
	StarterGarage = {
		ProximityPrompt = Vector2.new(0, 0), -- "Get your truck"
		PartsPrompt = Vector2.new(1, 0),
		SwapPrompt = Vector2.new(0.5, 1),
	},
}
local COVERING = { { "MotorTycoonUI", "CarryHud" }, { "ExploreHud", "ExploredLabel" } }
-- Pixels, checked on the iPhone 14 emulator: the columns sit between the daily chip and the RUN and jump buttons,
-- the first row just under the Yard / Codex / Paint / Map row.
local LEFT_FROM_RIGHT = 420
local COLUMN_STEP = 205
local TOP_FROM_BOTTOM = 158
local ROW_STEP = 66

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local original: { [ProximityPrompt]: Vector2 } = {}
local shown: { [ProximityPrompt]: Vector2 } = {} -- on screen now, with its column and row

local function currentCamera(): Camera?
	return Workspace.CurrentCamera
end

local function textRowScale(): number
	local ok, scale = pcall(function()
		return if GuiService.PreferredTextSize == Enum.FontSize.Size18
				or tostring(GuiService.PreferredTextSize):find("Largest")
			then 1.2
			else 1
	end)
	return if ok and typeof(scale) == "number" then scale else 1
end

local function compact(): boolean
	local camera = currentCamera()
	if not UserInputService.TouchEnabled or camera == nil then
		return false
	end
	return camera.ViewportSize.Y < 500 or camera.ViewportSize.X < 500
end

local function cover()
	local hide = compact() and next(shown) ~= nil
	for _, path in COVERING do
		local screen = playerGui:FindFirstChild(path[1])
		local item = screen and screen:FindFirstChild(path[2])
		if item and item:IsA("GuiObject") then
			item.Visible = not hide
		end
	end
end

local function pin()
	local camera = currentCamera()
	if camera == nil then
		return
	end
	local size = camera.ViewportSize
	local on = compact()
	local rowStep = math.round(ROW_STEP * textRowScale())
	for prompt, spot in shown do
		local building = prompt.Parent
		if not building or not building:IsA("BasePart") then
			continue
		end
		local offset = original[prompt]
		if on then
			local anchor = camera:WorldToViewportPoint(building.Position)
			local x: number
			local y: number
			if size.X < 520 then
				local marginX = math.min(92, math.floor(size.X * 0.28))
				local leftX = marginX
				local rightX = math.max(leftX + 1, size.X - marginX)
				x = leftX + (rightX - leftX) * spot.X
				y = math.clamp(size.Y - TOP_FROM_BOTTOM - 32 + spot.Y * rowStep, 110, size.Y - 64)
			else
				x = math.clamp(
					size.X - LEFT_FROM_RIGHT + spot.X * COLUMN_STEP,
					84,
					math.max(84, size.X - 84)
				)
				y = math.clamp(size.Y - TOP_FROM_BOTTOM + spot.Y * rowStep, 84, size.Y - 40)
			end
			offset = Vector2.new(math.round(x - anchor.X), math.round(anchor.Y - y))
		end
		if offset and prompt.UIOffset ~= offset then
			prompt.UIOffset = offset
		end
	end
end

local function watch(item: Instance)
	if item:IsA("ProximityPrompt") and item.Parent and SPOTS[item.Parent.Name] then
		original[item] = item.UIOffset
		item.Destroying:Connect(function()
			original[item] = nil
			shown[item] = nil
			cover()
		end)
	end
end

Workspace.DescendantAdded:Connect(watch)
for _, item in Workspace:GetDescendants() do
	watch(item)
end

ProximityPromptService.PromptShown:Connect(function(prompt: ProximityPrompt)
	local building = prompt.Parent
	local spots = building and SPOTS[building.Name]
	local spot = spots and spots[prompt.Name]
	if not spot then
		return
	end
	if not original[prompt] then
		original[prompt] = prompt.UIOffset
	end
	shown[prompt] = spot
	pin()
	cover()
	prompt.PromptHidden:Once(function()
		shown[prompt] = nil
		cover()
	end)
end)

-- The camera moves under the prompts, so they are re-pinned every frame while any is shown.
RunService:BindToRenderStep("PinPrompts", Enum.RenderPriority.Camera.Value + 1, function()
	if next(shown) then
		pin()
	end
end)
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(function()
	if next(shown) then
		pin()
	end
end)
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(cam: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				cover()
				if next(shown) then
					pin()
				end
			end)
		end
		cover()
		if next(shown) then
			pin()
		end
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end
