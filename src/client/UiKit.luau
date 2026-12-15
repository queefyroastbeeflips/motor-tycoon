--!strict
-- UiKit: small mobile, controller and accessibility helpers for the build lane's panels (M1).
--   UiKit.fit(frame, maxW, maxH)   panel that never exceeds 92 percent of the screen, centred under the goal banner
--   UiKit.enforce(gui)             every GuiButton under gui gets at least 44 x 44 px (new ones too)
--   UiKit.focusOnOpen(frame, pick) when the frame becomes visible on a gamepad, select pick() (clears on close)
--   UiKit.closeOnB(frame)          while the frame is open on a gamepad, B closes it
--   UiKit.textScale()              GuiService.PreferredTextSize as a multiplier (1 normal)
local ContextActionService = game:GetService("ContextActionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Workspace = game:GetService("Workspace")

local UiKit = {}

UiKit.PALETTE = {
	INK = Color3.fromRGB(24, 28, 36),
	CARD = Color3.fromRGB(36, 41, 52),
	ROW = Color3.fromRGB(46, 52, 66),
	ROW_ALT = Color3.fromRGB(44, 50, 64),
	ROW_ACTIVE = Color3.fromRGB(48, 66, 92),
	TRACK = Color3.fromRGB(20, 23, 30),
	TEXT = Color3.fromRGB(246, 246, 240),
	MUTED = Color3.fromRGB(175, 182, 196),
	GOLD = Color3.fromRGB(255, 205, 60),
	GREEN = Color3.fromRGB(50, 140, 80),
	BLUE = Color3.fromRGB(60, 110, 170),
	AMBER = Color3.fromRGB(215, 145, 45),
	RED = Color3.fromRGB(150, 55, 55),
	DISABLED = Color3.fromRGB(85, 85, 90),
	ON_GOLD = Color3.fromRGB(24, 28, 36),
	ERROR = Color3.fromRGB(255, 140, 130),
}

UiKit.FONTS = {
	TITLE = Enum.Font.GothamBlack,
	BOLD = Enum.Font.GothamBold,
	BODY = Enum.Font.GothamMedium,
	REGULAR = Enum.Font.Gotham,
}

UiKit.TYPE_SCALE = {
	TITLE = 20,
	HEADING = 16,
	BODY = 14,
	CAPTION = 12,
}

UiKit.MIN_READABLE_TEXT = 11

local MIN_TOUCH = 44
local fittedFrames: { [GuiObject]: Vector2 } = setmetatable({}, { __mode = "k" }) :: any
local layoutHooked = false

local function applyFitLayout(frame: GuiObject, maxW: number, maxH: number)
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local limit = frame:FindFirstChildOfClass("UISizeConstraint")
		or Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(maxW, maxH)
	limit.MinSize = Vector2.new(260, 220)
	limit.Parent = frame

	if viewport.Y < 500 then
		-- Short phone screens (e.g. 640x360): anchor above CarryHud (1, -64, 30 px tall) and bottom buttons.
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.new(0.5, 0, 1, -100)
		frame.Size = UDim2.new(0.92, 0, 1, -108)
	elseif viewport.X < 1530 then
		-- Narrow / portrait screens (e.g. 360x640): keep panel above CarryHud (1, -64) and below top banners.
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.new(0.5, 0, 1, -100)
		frame.Size = UDim2.new(0.92, 0, 1, -198)
	else
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.new(0.5, 0, 0.5, 20)
		frame.Size = UDim2.new(0.92, 0, 0.8, -24)
	end
end

local function refreshAllFits()
	for frame, maxSize in fittedFrames do
		if frame.Parent then
			applyFitLayout(frame, maxSize.X, maxSize.Y)
		end
	end
end

local function ensureFitListener()
	if layoutHooked then
		return
	end
	layoutHooked = true
	local activeConn: RBXScriptConnection? = nil
	local function bindCamera(camera: Camera?)
		if activeConn then
			activeConn:Disconnect()
			activeConn = nil
		end
		if camera then
			activeConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshAllFits)
		end
		refreshAllFits()
	end
	bindCamera(Workspace.CurrentCamera)
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(Workspace.CurrentCamera)
	end)
end

-- "$1,250": money with thousands commas, so big prices read at a glance.
function UiKit.money(amount: number): string
	local text = tostring(math.floor(math.abs(amount) + 0.5))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return (if amount < 0 then "-$" else "$") .. text
end

function UiKit.fit(frame: GuiObject, maxW: number, maxH: number)
	fittedFrames[frame] = Vector2.new(maxW, maxH)
	ensureFitListener()
	applyFitLayout(frame, maxW, maxH)
end

local function grow(button: GuiButton)
	if button.Size.X.Scale == 0 and button.Size.X.Offset < MIN_TOUCH then
		button.Size = UDim2.new(0, MIN_TOUCH, button.Size.Y.Scale, button.Size.Y.Offset)
	end
	if button.Size.Y.Scale == 0 and button.Size.Y.Offset < MIN_TOUCH then
		button.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, MIN_TOUCH)
	end
end

local function growGrid(layout: UIGridLayout)
	if layout.CellSize.Y.Scale == 0 and layout.CellSize.Y.Offset < MIN_TOUCH then
		layout.CellSize = UDim2.new(layout.CellSize.X.Scale, layout.CellSize.X.Offset, 0, MIN_TOUCH)
	end
end

local function fix(d: Instance)
	if d:IsA("GuiButton") then
		grow(d)
	elseif d:IsA("UIGridLayout") then
		growGrid(d)
	end
end

function UiKit.enforce(gui: Instance)
	for _, d in gui:GetDescendants() do
		fix(d)
	end
	gui.DescendantAdded:Connect(fix)
end

function UiKit.focusOnOpen(frame: GuiObject, pick: () -> GuiObject?)
	frame.SelectionGroup = true
	frame.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	for _, d in frame:GetDescendants() do
		if d:IsA("ScrollingFrame") then
			d.Selectable = false
		end
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not UserInputService.GamepadEnabled then
			return
		end
		if frame.Visible then
			task.defer(function()
				GuiService.SelectedObject = pick()
			end)
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame) then
			GuiService.SelectedObject = nil
		end
	end)
end

local closers = 0

function UiKit.closeOnB(frame: GuiObject)
	closers += 1
	local name = "UiKitClose" .. closers
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then
			ContextActionService:UnbindAction(name)
		elseif UserInputService.GamepadEnabled then
			ContextActionService:BindActionAtPriority(name, function(_, state: Enum.UserInputState)
				if state == Enum.UserInputState.Begin then
					frame.Visible = false
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.ButtonB)
		end
	end)
end

function UiKit.textScale(): number
	local ok, size = pcall(function()
		return GuiService.PreferredTextSize
	end)
	if not ok then
		return 1
	end
	local name = tostring(size)
	if name:find("Large") then
		return 1.2
	elseif name:find("Larger") or name:find("Largest") then
		return 1.4
	end
	return 1
end

function UiKit.fontSize(base: number): number
	return math.floor(base * UiKit.textScale() + 0.5)
end

local activeUiShots = 0

-- Plays a UI feedback cue configured in Config/Audio.UI_SOUNDS (click, toggle, success, error, cash).
-- No-op when muted, volume is 0, or the placeholder id in Config/Audio is still "".
function UiKit.playFeedback(kind: string)
	local okCfg, Audio = pcall(function()
		local cfg = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
		return require(cfg:WaitForChild("Audio")) :: any
	end)
	if not (okCfg and typeof(Audio) == "table") then
		return
	end
	local spec = Audio.UI_SOUNDS and Audio.UI_SOUNDS[kind]
	if not spec or typeof(spec.id) ~= "string" or spec.id == "" then
		return
	end
	local player = Players.LocalPlayer
	if player and player:GetAttribute("SfxMuted") == true then
		return
	end
	local volScale = 1
	if player then
		local okS, Settings = pcall(function()
			local cfg = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
			return require(cfg:WaitForChild("Settings")) :: any
		end)
		if okS and typeof(Settings) == "table" and typeof(Settings.get) == "function" then
			local raw = Settings.get(player, "sfxVolume")
			if typeof(raw) == "number" then
				volScale = raw
			end
		end
	end
	if volScale <= 0 or activeUiShots >= (Audio.MAX_ONE_SHOTS or 6) then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "UiFeedback_" .. kind
	sound.SoundId = spec.id
	sound.Volume = (spec.volume or 0.5) * volScale
	sound.PlaybackSpeed = spec.pitch or 1
	local sfxGroup = SoundService:FindFirstChild("MotorTycoonSfx")
	if sfxGroup and sfxGroup:IsA("SoundGroup") then
		sound.SoundGroup = sfxGroup
	end
	sound.Parent = SoundService
	activeUiShots += 1
	local freed = false
	local function free()
		if not freed then
			freed = true
			activeUiShots = math.max(0, activeUiShots - 1)
		end
	end
	sound.Ended:Once(free)
	sound:Play()
	Debris:AddItem(sound, 3)
	task.delay(3, free)
end

-- Wires a button to play the given feedback kind once, marking it so AudioFx does not double-play click.
function UiKit.wireFeedback(button: GuiButton, kind: string?)
	if button:GetAttribute("UiFeedbackHooked") then
		return
	end
	local cue = kind or "click"
	button:SetAttribute("UiFeedbackHooked", cue)
	if cue ~= "click" then
		button:SetAttribute("UiFeedbackCustom", true)
	end
	button.Activated:Connect(function()
		UiKit.playFeedback(cue)
	end)
end

-- Classifies a server Notify string and triggers the matching feedback hook (error / cash / success).
function UiKit.notifyFeedback(text: string): string
	local okCfg, Audio = pcall(function()
		local cfg = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
		return require(cfg:WaitForChild("Audio")) :: any
	end)
	if not (okCfg and typeof(Audio) == "table" and typeof(Audio.classifyNotify) == "function") then
		return "info"
	end
	local kind = Audio.classifyNotify(text)
	if kind ~= "info" then
		UiKit.playFeedback(kind)
	end
	return kind
end

return UiKit
