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

export type RgbTriplet = { number }

UiKit.PALETTE_RGB = {
	INK = { 24, 28, 36 },
	CARD = { 36, 41, 52 },
	ROW = { 46, 52, 66 },
	ROW_ALT = { 44, 50, 64 },
	ROW_ACTIVE = { 48, 66, 92 },
	TRACK = { 20, 23, 30 },
	TEXT = { 246, 246, 240 },
	MUTED = { 182, 190, 204 },
	GOLD = { 255, 205, 60 },
	GREEN = { 34, 126, 66 },
	BLUE = { 54, 106, 168 },
	AMBER = { 166, 92, 16 },
	RED = { 182, 62, 62 },
	DISABLED = { 85, 85, 90 },
	ON_GOLD = { 24, 28, 36 },
	ERROR = { 255, 148, 138 },
	SUCCESS_TEXT = { 106, 222, 146 },
	INFO_TEXT = { 132, 194, 255 },
	WARN_TEXT = { 255, 196, 88 },
} :: { [string]: RgbTriplet }

-- Okabe-Ito-inspired colorblind-safe tokens: zero red-green confusion while meeting >= 4.5:1 WCAG AA contrast.
UiKit.COLORBLIND_RGB = {
	INK = { 22, 26, 34 },
	CARD = { 34, 39, 50 },
	ROW = { 44, 50, 64 },
	ROW_ALT = { 42, 48, 62 },
	ROW_ACTIVE = { 46, 64, 90 },
	TRACK = { 18, 22, 28 },
	TEXT = { 248, 248, 244 },
	MUTED = { 188, 196, 210 },
	GOLD = { 240, 210, 70 },
	GREEN = { 0, 124, 116 }, -- teal-cyan replaces grass green
	BLUE = { 34, 104, 174 },
	AMBER = { 176, 84, 14 },
	RED = { 186, 58, 42 }, -- vermilion distinct from teal-green (>= 3.0:1 vs INK & >= 4.5:1 under TEXT)
	DISABLED = { 85, 85, 90 },
	ON_GOLD = { 22, 26, 34 },
	ERROR = { 255, 172, 118 },
	SUCCESS_TEXT = { 104, 226, 210 },
	INFO_TEXT = { 128, 200, 255 },
	WARN_TEXT = { 255, 192, 96 },
} :: { [string]: RgbTriplet }

UiKit.MIN_TEXT_CONTRAST = 4.5
UiKit.MIN_CHROME_CONTRAST = 3.0

local color3ToRgb: { [Color3]: RgbTriplet } = setmetatable({}, { __mode = "k" }) :: any

local function buildPalette(rgbMap: { [string]: RgbTriplet }): { [string]: Color3 }
	local out: { [string]: Color3 } = {}
	for key, c in rgbMap do
		local col = Color3.fromRGB(c[1], c[2], c[3])
		color3ToRgb[col] = c
		out[key] = col
	end
	return out
end

UiKit.STANDARD_PALETTE = buildPalette(UiKit.PALETTE_RGB)
UiKit.COLORBLIND_PALETTE = buildPalette(UiKit.COLORBLIND_RGB)
UiKit.PALETTE = buildPalette(UiKit.PALETTE_RGB)

local function linearChannel(c255: number): number
	local v = math.clamp(c255, 0, 255) / 255
	return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
end

function UiKit.luminance(rgb: RgbTriplet): number
	return 0.2126 * linearChannel(rgb[1])
		+ 0.7152 * linearChannel(rgb[2])
		+ 0.0722 * linearChannel(rgb[3])
end

function UiKit.contrastRatioRgb(a: RgbTriplet, b: RgbTriplet): number
	local la = UiKit.luminance(a)
	local lb = UiKit.luminance(b)
	local hi = math.max(la, lb)
	local lo = math.min(la, lb)
	return (hi + 0.05) / (lo + 0.05)
end

local function resolveRgb(c: Color3): RgbTriplet?
	local raw = c :: any
	local r, g, b = raw.R, raw.G, raw.B
	if typeof(r) == "number" and typeof(g) == "number" and typeof(b) == "number" then
		return { math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5) }
	end
	return color3ToRgb[c]
end

function UiKit.contrastRatioColor3(a: Color3, b: Color3): number
	local ar = resolveRgb(a)
	local br = resolveRgb(b)
	if not ar or not br then
		return 1
	end
	return UiKit.contrastRatioRgb(ar, br)
end

function UiKit.meetsTextContrast(fg: Color3, bg: Color3): boolean
	return UiKit.contrastRatioColor3(fg, bg) >= UiKit.MIN_TEXT_CONTRAST
end

function UiKit.meetsChromeContrast(fg: Color3, bg: Color3): boolean
	return UiKit.contrastRatioColor3(fg, bg) >= UiKit.MIN_CHROME_CONTRAST
end

function UiKit.auditPaletteContrast(palette: { [string]: Color3 }?): (boolean, { string })
	local pal = palette or UiKit.PALETTE
	local errors: { string } = {}
	local surfaces = { "INK", "CARD", "ROW", "ROW_ALT", "ROW_ACTIVE", "TRACK" }
	local textFgs = { "TEXT", "MUTED", "GOLD", "ERROR", "SUCCESS_TEXT", "INFO_TEXT", "WARN_TEXT" }
	local buttonBgs = { "GREEN", "BLUE", "AMBER", "RED", "DISABLED" }
	local chromeAccents = {
		"GOLD",
		"GREEN",
		"BLUE",
		"AMBER",
		"RED",
		"ERROR",
		"SUCCESS_TEXT",
		"INFO_TEXT",
		"WARN_TEXT",
	}
	for _, bgKey in surfaces do
		local bg = pal[bgKey]
		for _, fgKey in textFgs do
			local fg = pal[fgKey]
			if bg and fg then
				local ratio = UiKit.contrastRatioColor3(fg, bg)
				if ratio < UiKit.MIN_TEXT_CONTRAST then
					table.insert(
						errors,
						string.format(
							"%s on %s = %.2f < %.1f",
							fgKey,
							bgKey,
							ratio,
							UiKit.MIN_TEXT_CONTRAST
						)
					)
				end
			end
		end
	end
	for _, btnKey in buttonBgs do
		local btn = pal[btnKey]
		if btn and pal.TEXT then
			local ratio = UiKit.contrastRatioColor3(pal.TEXT, btn)
			if ratio < UiKit.MIN_TEXT_CONTRAST then
				table.insert(
					errors,
					string.format(
						"TEXT on %s = %.2f < %.1f",
						btnKey,
						ratio,
						UiKit.MIN_TEXT_CONTRAST
					)
				)
			end
		end
	end
	if pal.ON_GOLD and pal.GOLD then
		local ratio = UiKit.contrastRatioColor3(pal.ON_GOLD, pal.GOLD)
		if ratio < UiKit.MIN_TEXT_CONTRAST then
			table.insert(
				errors,
				string.format("ON_GOLD on GOLD = %.2f < %.1f", ratio, UiKit.MIN_TEXT_CONTRAST)
			)
		end
	end
	for _, bgKey in { "INK", "TRACK" } do
		local bg = pal[bgKey]
		for _, chKey in chromeAccents do
			local ch = pal[chKey]
			if bg and ch then
				local ratio = UiKit.contrastRatioColor3(ch, bg)
				if ratio < UiKit.MIN_CHROME_CONTRAST then
					table.insert(
						errors,
						string.format(
							"chrome %s on %s = %.2f < %.1f",
							chKey,
							bgKey,
							ratio,
							UiKit.MIN_CHROME_CONTRAST
						)
					)
				end
			end
		end
	end
	return #errors == 0, errors
end

local colorblindEnabled = false
local paletteListeners: { (boolean) -> () } = {}

function UiKit.isColorblindSafe(): boolean
	local player = Players.LocalPlayer
	if player then
		local attr = player:GetAttribute("Client_ColorblindSafe")
		if typeof(attr) == "boolean" then
			return attr
		end
	end
	return colorblindEnabled
end

function UiKit.activePalette(colorblindSafe: boolean?): { [string]: Color3 }
	local useCb = if typeof(colorblindSafe) == "boolean"
		then colorblindSafe
		else UiKit.isColorblindSafe()
	return if useCb then UiKit.COLORBLIND_PALETTE else UiKit.STANDARD_PALETTE
end

function UiKit.setColorblindSafe(enabled: boolean)
	colorblindEnabled = enabled == true
	local player = Players.LocalPlayer
	if player and typeof(player.SetAttribute) == "function" then
		pcall(function()
			player:SetAttribute("Client_ColorblindSafe", colorblindEnabled)
		end)
	end
	local source = if colorblindEnabled then UiKit.COLORBLIND_PALETTE else UiKit.STANDARD_PALETTE
	for key, col in source do
		UiKit.PALETTE[key] = col
	end
	for _, listener in paletteListeners do
		listener(colorblindEnabled)
	end
end

function UiKit.onPaletteChanged(callback: (boolean) -> ())
	table.insert(paletteListeners, callback)
end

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

UiKit.MIN_BODY_TEXT = 14
-- Deprecated compatibility alias; kept >= MIN_BODY_TEXT while all callers migrate to UiKit.MIN_BODY_TEXT.
UiKit.MIN_READABLE_TEXT = UiKit.MIN_BODY_TEXT

UiKit.VIEWPORTS = {
	PHONE_PORTRAIT = Vector2.new(360, 640),
	PHONE_LANDSCAPE = Vector2.new(640, 360),
	TABLET_PORTRAIT = Vector2.new(768, 1024),
	TABLET_LANDSCAPE = Vector2.new(1024, 768),
	DESKTOP = Vector2.new(1920, 1080),
}

export type SafeAreaInsets = {
	top: number,
	bottom: number,
	left: number,
	right: number,
}

export type FitRect = {
	width: number,
	height: number,
	left: number,
	top: number,
	right: number,
	bottom: number,
	fitsSafeArea: boolean,
}

local MIN_TOUCH = 44
local MIN_PANEL_W = 260
local MIN_PANEL_H = 220
local BOTTOM_HUD_MARGIN = 100
local fittedFrames: { [GuiObject]: Vector2 } = setmetatable({}, { __mode = "k" }) :: any
local layoutHooked = false

local function finitePositive(value: number?, fallback: number): number
	if typeof(value) == "number" and value == value and value > 0 and value < math.huge then
		return value
	end
	return fallback
end

-- Returns safe-area insets keeping modal panels clear of top banners and bottom HUD bars across phone, tablet, and desktop.
function UiKit.safeAreaInsets(viewportW: number, viewportH: number): SafeAreaInsets
	local vw = finitePositive(viewportW, 1920)
	local vh = finitePositive(viewportH, 1080)
	local sideInset = vw * 0.04
	if vh < 500 then
		return {
			top = 8,
			bottom = BOTTOM_HUD_MARGIN,
			left = sideInset,
			right = sideInset,
		}
	elseif vw < 1530 then
		return {
			top = 98,
			bottom = BOTTOM_HUD_MARGIN,
			left = sideInset,
			right = sideInset,
		}
	end
	return {
		top = math.max(0, 0.1 * vh + 32),
		bottom = math.max(0, 0.1 * vh - 8),
		left = sideInset,
		right = sideInset,
	}
end

-- Computes exact UiKit.fit panel bounds and verifies the panel stays within viewport safe-area margins.
function UiKit.fitRect(viewportW: number, viewportH: number, maxW: number, maxH: number): FitRect
	local vw = finitePositive(viewportW, 1920)
	local vh = finitePositive(viewportH, 1080)
	local capW = math.max(MIN_PANEL_W, finitePositive(maxW, 480))
	local capH = math.max(MIN_PANEL_H, finitePositive(maxH, 420))
	local insets = UiKit.safeAreaInsets(vw, vh)

	local rawW = 0.92 * vw
	local rawH: number
	local anchorY: number
	local posY: number
	if vh < 500 then
		rawH = vh - 108
		anchorY = 1
		posY = vh - BOTTOM_HUD_MARGIN
	elseif vw < 1530 then
		rawH = vh - 198
		anchorY = 1
		posY = vh - BOTTOM_HUD_MARGIN
	else
		rawH = 0.8 * vh - 24
		anchorY = 0.5
		posY = 0.5 * vh + 20
	end

	local width = math.clamp(rawW, MIN_PANEL_W, capW)
	local height = math.clamp(rawH, MIN_PANEL_H, capH)
	local left = 0.5 * vw - 0.5 * width
	local right = left + width
	local top = posY - anchorY * height
	local bottom = top + height

	local eps = 1e-6
	local fitsSafeArea = left >= -eps
		and right <= vw + eps
		and top >= -eps
		and bottom <= vh - insets.bottom + eps
		and left >= insets.left - eps
		and right <= vw - insets.right + eps
		and top >= insets.top - eps

	return {
		width = width,
		height = height,
		left = left,
		top = top,
		right = right,
		bottom = bottom,
		fitsSafeArea = fitsSafeArea,
	}
end

-- Clamps readable primary body/button text size to at least UiKit.MIN_BODY_TEXT (14 px).
function UiKit.enforceMinBodyText(size: number?): number
	if typeof(size) ~= "number" or size ~= size or size == math.huge or size == -math.huge then
		return UiKit.MIN_BODY_TEXT
	end
	return math.max(UiKit.MIN_BODY_TEXT, size)
end

local function applyFitLayout(frame: GuiObject, maxW: number, maxH: number)
	local camera = Workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	local limit = frame:FindFirstChildOfClass("UISizeConstraint")
		or Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(maxW, maxH)
	limit.MinSize = Vector2.new(MIN_PANEL_W, MIN_PANEL_H)
	limit.Parent = frame

	if viewport.Y < 500 then
		-- Short phone screens (e.g. 640x360): anchor above CarryHud (1, -64, 30 px tall) and bottom buttons.
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.new(0.5, 0, 1, -BOTTOM_HUD_MARGIN)
		frame.Size = UDim2.new(0.92, 0, 1, -108)
	elseif viewport.X < 1530 then
		-- Narrow / portrait screens (e.g. 360x640): keep panel above CarryHud (1, -64) and below top banners.
		frame.AnchorPoint = Vector2.new(0.5, 1)
		frame.Position = UDim2.new(0.5, 0, 1, -BOTTOM_HUD_MARGIN)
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

function UiKit.wireFocusOrder(items: { GuiObject }, columns: number?, wrap: boolean?)
	local count = #items
	if count == 0 then
		return
	end
	local cols = if typeof(columns) == "number" and columns >= 1 then math.floor(columns) else 1
	local shouldWrap = wrap == true
	for i, item in items do
		if cols == 1 then
			local prevItem: GuiObject? = if i > 1
				then items[i - 1]
				elseif shouldWrap then items[count]
				else nil
			local nextItem: GuiObject? = if i < count
				then items[i + 1]
				elseif shouldWrap then items[1]
				else nil
			item.NextSelectionUp = prevItem :: any
			item.NextSelectionDown = nextItem :: any
		else
			local leftItem: GuiObject? = if i > 1 then items[i - 1] else nil
			local rightItem: GuiObject? = if i < count then items[i + 1] else nil
			local upIdx = i - cols
			local downIdx = i + cols
			item.NextSelectionLeft = leftItem :: any
			item.NextSelectionRight = rightItem :: any
			item.NextSelectionUp = (if upIdx >= 1 then items[upIdx] else nil) :: any
			item.NextSelectionDown = (if downIdx <= count then items[downIdx] else nil) :: any
		end
	end
end

function UiKit.focusOnOpen(frame: GuiObject, pick: () -> GuiObject?)
	frame.SelectionGroup = true
	frame.SelectionBehaviorUp = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorDown = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorLeft = Enum.SelectionBehavior.Stop
	frame.SelectionBehaviorRight = Enum.SelectionBehavior.Stop
	local function disableScrollFocus(inst: Instance)
		if inst:IsA("ScrollingFrame") then
			inst.Selectable = false
		end
	end
	for _, d in frame:GetDescendants() do
		disableScrollFocus(d)
	end
	frame.DescendantAdded:Connect(disableScrollFocus)
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			local inputName = UserInputService:GetLastInputType().Name
			local isNav = UserInputService.GamepadEnabled
				or string.sub(inputName, 1, 7) == "Gamepad"
				or inputName == "Keyboard"
			if isNav then
				task.defer(function()
					if frame.Visible then
						local target = pick()
						if target then
							GuiService.SelectedObject = target
						end
					end
				end)
			end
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
		else
			ContextActionService:BindActionAtPriority(
				name,
				function(_, state: Enum.UserInputState, input: InputObject?)
					if state ~= Enum.UserInputState.Begin then
						return Enum.ContextActionResult.Pass
					end
					if
						input
						and input.KeyCode == Enum.KeyCode.Escape
						and UserInputService:GetFocusedTextBox() ~= nil
					then
						local box = UserInputService:GetFocusedTextBox()
						if box then
							box:ReleaseFocus()
						end
						return Enum.ContextActionResult.Sink
					end
					frame.Visible = false
					return Enum.ContextActionResult.Sink
				end,
				false,
				Enum.ContextActionPriority.High.Value + 1,
				Enum.KeyCode.ButtonB,
				Enum.KeyCode.Escape
			)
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
	if name:find("Larger") or name:find("Largest") then
		return 1.4
	elseif name:find("Large") then
		return 1.2
	end
	return 1
end

function UiKit.fontSize(base: number): number
	local clean = if typeof(base) == "number"
			and base == base
			and base > 0
			and base < math.huge
		then base
		else UiKit.MIN_BODY_TEXT
	return math.floor(clean * UiKit.textScale() + 0.5)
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
