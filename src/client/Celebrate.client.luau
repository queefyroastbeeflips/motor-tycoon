--!strict
-- Joyful-moment banner: a big title, a line of text, UIStroke glow pulse, short entrance/exit tweens,
-- falling confetti and a rising chime. Honors reduced motion (Settings / GuiService.ReducedMotionEnabled). Display only.
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Audio = require(Shared:WaitForChild("Config"):WaitForChild("Audio"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local F = UiKit.FONTS

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "Celebrate"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.IgnoreGuiInset = true
gui.Parent = playerGui

local activeBanner: Frame? = nil
local activeBannerLimit: UISizeConstraint? = nil
local activeBannerScale: UIScale? = nil
local activeGlow: UIStroke? = nil
local activeTitle: TextLabel? = nil
local activeSub: TextLabel? = nil
local activePulse: Tween? = nil
local activeSound: Sound? = nil
local activeConfetti: { Frame } = {}
local lastCelebrateAt = 0
local CELEBRATE_DEBOUNCE = 0.65

local function bannerMetrics()
	local cam = workspace.CurrentCamera
	local view = if cam then cam.ViewportSize else Vector2.new(1920, 1080)
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	local short = view.Y < 500
	local narrow = view.X < 500
	local titleH =
		math.clamp(math.floor((if short then 40 else 48) * (0.65 + 0.35 * scale) + 0.5), 40, 56)
	local subH =
		math.clamp(math.floor((if short then 32 else 36) * (0.6 + 0.4 * scale) + 0.5), 32, 44)
	local bannerH = math.max(if short then 84 else 96, titleH + subH + 14)
	local bannerMaxW = if narrow
		then math.max(240, view.X - 28)
		elseif short then math.clamp(view.X - 252, 280, 420)
		else math.clamp(math.floor(520 * (0.75 + 0.25 * scale) + 0.5), 520, 580)
	local goalY = if short then 58 elseif view.Y < 700 then 140 else 170
	return bannerH, bannerMaxW, goalY, titleH, subH
end

local function clearConfetti()
	for i = #activeConfetti, 1, -1 do
		local piece = table.remove(activeConfetti, i)
		if piece and piece.Parent then
			piece:Destroy()
		end
	end
end

local function cleanupActiveEffects()
	if activePulse then
		activePulse:Cancel()
		activePulse = nil
	end
	for _, target in
		{
			activeBanner :: Instance?,
			activeBannerScale :: Instance?,
			activeTitle :: Instance?,
			activeSub :: Instance?,
			activeGlow :: Instance?,
		}
	do
		if target then
			Motion.cancel(target)
		end
	end
	if activeSound then
		activeSound:Stop()
		activeSound:Destroy()
		activeSound = nil
	end
	clearConfetti()
	if activeBanner and activeBanner.Parent then
		activeBanner:Destroy()
	end
	activeBanner = nil
	activeBannerLimit = nil
	activeBannerScale = nil
	activeGlow = nil
	activeTitle = nil
	activeSub = nil
end

local function chime()
	local sfxVolume = Settings.get(player, "sfxVolume") :: number
	if player:GetAttribute("SfxMuted") == true or sfxVolume <= 0 or Audio.IDS.celebrate == "" then
		return
	end
	local sound = Instance.new("Sound")
	sound.SoundId = Audio.IDS.celebrate
	sound.Volume = 0.6 * sfxVolume
	sound.Parent = SoundService
	activeSound = sound
	sound:Play()
	Debris:AddItem(sound, 5)
	task.delay(5, function()
		if activeSound == sound then
			activeSound = nil
		end
	end)
end

local function confetti()
	if Settings.get(player, "lowGraphics") == true or Motion.isReduced(player) then
		return
	end
	clearConfetti()
	local pal = UiKit.PALETTE
	local colors = { pal.GOLD, pal.GREEN, pal.BLUE, pal.AMBER, pal.ERROR }
	for i = 1, 40 do
		local piece = Instance.new("Frame")
		piece.Size = UDim2.fromOffset(8, 12)
		piece.BackgroundColor3 = colors[(i % #colors) + 1]
		piece.BorderSizePixel = 0
		piece.Rotation = math.random(0, 180)
		piece.Position = UDim2.new(math.random(), 0, 0, -20)
		piece.Parent = gui
		table.insert(activeConfetti, piece)
		Motion.tween(
			piece,
			TweenInfo.new(1.6 + math.random() * 1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{
				Position = UDim2.new(piece.Position.X.Scale, math.random(-60, 60), 1, 20),
				Rotation = piece.Rotation + math.random(180, 540),
			},
			{ player = player }
		)
		Debris:AddItem(piece, 3.2)
		task.delay(3.25, function()
			for idx = #activeConfetti, 1, -1 do
				if activeConfetti[idx] == piece then
					table.remove(activeConfetti, idx)
				end
			end
			if piece.Parent then
				piece:Destroy()
			end
		end)
	end
end

local function applyPalette()
	local pal = UiKit.PALETTE
	if activeBanner and activeBanner.Parent then
		activeBanner.BackgroundColor3 = pal.INK
	end
	if activeGlow and activeGlow.Parent then
		activeGlow.Color = pal.GOLD
	end
	if activeTitle and activeTitle.Parent then
		activeTitle.TextColor3 = pal.GOLD
	end
	if activeSub and activeSub.Parent then
		activeSub.TextColor3 = pal.TEXT
	end
end

UiKit.onPaletteChanged(function()
	applyPalette()
end)

local function onMotionOrGraphicsChanged()
	if Motion.isReduced(player) or Settings.get(player, "lowGraphics") == true then
		if activePulse then
			activePulse:Cancel()
			activePulse = nil
		end
		for _, target in
			{
				activeBanner :: Instance?,
				activeBannerScale :: Instance?,
				activeTitle :: Instance?,
				activeSub :: Instance?,
				activeGlow :: Instance?,
			}
		do
			if target then
				Motion.cancel(target)
			end
		end
		clearConfetti()
		if activeBanner and activeBanner.Parent then
			local _, _, goalY = bannerMetrics()
			activeBanner.Position = UDim2.new(0.5, 0, 0, goalY)
			activeBanner.BackgroundTransparency = 0.08
		end
		if activeBannerScale and activeBannerScale.Parent then
			activeBannerScale.Scale = 1
		end
		if activeTitle and activeTitle.Parent then
			activeTitle.TextTransparency = 0
		end
		if activeSub and activeSub.Parent then
			activeSub.TextTransparency = 0
		end
		if activeGlow and activeGlow.Parent then
			activeGlow.Thickness = 2.5
			activeGlow.Transparency = 0.2
		end
	end
end
player:GetAttributeChangedSignal("Setting_reducedMotion"):Connect(onMotionOrGraphicsChanged)
player:GetAttributeChangedSignal("ReducedMotion"):Connect(onMotionOrGraphicsChanged)
GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(onMotionOrGraphicsChanged)
player:GetAttributeChangedSignal(Settings.ATTR .. "lowGraphics"):Connect(onMotionOrGraphicsChanged)

local function applyBannerTextScale()
	local bannerH, bannerMaxW, goalY, titleH, subH = bannerMetrics()
	local titlePx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(26))
	local subPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(18))
	if activeBanner and activeBanner.Parent then
		activeBanner.Size = UDim2.new(0.84, 0, 0, bannerH)
		activeBanner.Position = UDim2.new(0.5, 0, 0, goalY)
	end
	if activeBannerLimit and activeBannerLimit.Parent then
		activeBannerLimit.MaxSize = Vector2.new(bannerMaxW, bannerH)
	end
	if activeTitle and activeTitle.Parent then
		activeTitle.Size = UDim2.new(1, -20, 0, titleH)
		activeTitle.TextSize = titlePx
		local tLim = activeTitle:FindFirstChildOfClass("UITextSizeConstraint")
		if tLim then
			tLim.MinTextSize = UiKit.MIN_BODY_TEXT
			tLim.MaxTextSize = titlePx
		end
	end
	if activeSub and activeSub.Parent then
		activeSub.Position = UDim2.fromOffset(10, titleH + 6)
		activeSub.Size = UDim2.new(1, -20, 0, subH)
		activeSub.TextSize = subPx
		local sLim = activeSub:FindFirstChildOfClass("UITextSizeConstraint")
		if sLim then
			sLim.MinTextSize = UiKit.MIN_BODY_TEXT
			sLim.MaxTextSize = subPx
		end
	end
end
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyBannerTextScale)
do
	local camConn: RBXScriptConnection? = nil
	local function bindCamera(cam: Camera?)
		if camConn then
			camConn:Disconnect()
			camConn = nil
		end
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(applyBannerTextScale)
		end
		applyBannerTextScale()
	end
	bindCamera(workspace.CurrentCamera)
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		bindCamera(workspace.CurrentCamera)
	end)
end

Remotes.get("Celebrate").OnClientEvent:Connect(function(info: any)
	if typeof(info) ~= "table" then
		return
	end
	local now = os.clock()
	if (now - lastCelebrateAt) < CELEBRATE_DEBOUNCE then
		return
	end
	lastCelebrateAt = now
	cleanupActiveEffects()

	local bannerH, bannerMaxW, goalY, titleH, subH = bannerMetrics()

	local pal = UiKit.PALETTE
	local banner = Instance.new("Frame")
	banner.Name = "CelebrateBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, goalY)
	banner.Size = UDim2.new(0.84, 0, 0, bannerH)
	banner.BackgroundColor3 = pal.INK
	banner.BackgroundTransparency = 0.08
	banner.Parent = gui
	activeBanner = banner

	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(bannerMaxW, bannerH)
	limit.Parent = banner
	activeBannerLimit = limit
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = banner

	local glow = Instance.new("UIStroke")
	glow.Name = "CelebrateGlow"
	glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	glow.Color = pal.GOLD
	glow.Thickness = 2.5
	glow.Transparency = 0.2
	glow.Parent = banner
	activeGlow = glow

	local bannerScale = Instance.new("UIScale")
	bannerScale.Scale = 1
	bannerScale.Parent = banner
	activeBannerScale = bannerScale

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -20, 0, titleH)
	title.Position = UDim2.fromOffset(10, 4)
	title.TextScaled = true
	title.TextWrapped = true
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.Font = F.TITLE
	title.TextColor3 = pal.GOLD
	title.Text = if info.title ~= nil
		then tostring(info.title)
		else Strings.t("CELEBRATE_DEFAULT_TITLE")
	title.Parent = banner
	local titleLim = Instance.new("UITextSizeConstraint")
	titleLim.MaxTextSize = UiKit.fontSize(26)
	titleLim.MinTextSize = UiKit.MIN_BODY_TEXT
	titleLim.Parent = title
	activeTitle = title

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, -20, 0, subH)
	sub.Position = UDim2.fromOffset(10, titleH + 6)
	sub.TextScaled = true
	sub.TextWrapped = true
	sub.TextTruncate = Enum.TextTruncate.AtEnd
	sub.Font = F.REGULAR
	sub.TextColor3 = pal.TEXT
	sub.Text = if info.subtitle ~= nil then tostring(info.subtitle) else ""
	sub.Parent = banner
	local subLim = Instance.new("UITextSizeConstraint")
	subLim.MaxTextSize = UiKit.fontSize(18)
	subLim.MinTextSize = UiKit.MIN_BODY_TEXT
	subLim.Parent = sub
	activeSub = sub

	chime()
	local reduced = Motion.isReduced(player)
	if reduced then
		task.delay(4.2, function()
			if banner.Parent then
				banner:Destroy()
			end
			if activeBanner == banner then
				activeBanner = nil
			end
		end)
		return
	end

	banner.Position = UDim2.new(0.5, 0, 0, -120)
	banner.BackgroundTransparency = 1
	title.TextTransparency = 1
	sub.TextTransparency = 1
	glow.Transparency = 1
	bannerScale.Scale = 0.92

	local enterInfo = TweenInfo.new(0.38, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	Motion.tween(banner, enterInfo, {
		Position = UDim2.new(0.5, 0, 0, goalY),
		BackgroundTransparency = 0.08,
	})
	Motion.tween(bannerScale, enterInfo, { Scale = 1 })
	local fadeIn = TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	Motion.tween(title, fadeIn, { TextTransparency = 0 })
	Motion.tween(sub, fadeIn, { TextTransparency = 0 })
	Motion.tween(glow, fadeIn, { Transparency = 0.12 })

	local pulse = Motion.tween(
		glow,
		TweenInfo.new(0.55, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, 4, true),
		{ Thickness = 4.5, Transparency = 0.45 },
		{ play = false }
	)
	activePulse = pulse
	task.delay(0.26, function()
		if banner.Parent and pulse and activePulse == pulse then
			pulse:Play()
		end
	end)
	if Settings.get(player, "lowGraphics") ~= true then
		Motion.burst(confetti, nil, player)
	end

	task.delay(3.9, function()
		if not banner.Parent or activeBanner ~= banner then
			return
		end
		if pulse then
			pulse:Cancel()
		end
		if activePulse == pulse then
			activePulse = nil
		end
		local exitInfo = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Motion.tween(title, exitInfo, { TextTransparency = 1 })
		Motion.tween(sub, exitInfo, { TextTransparency = 1 })
		Motion.tween(glow, exitInfo, { Transparency = 1 })
		Motion.tween(banner, exitInfo, {
			Position = UDim2.new(0.5, 0, 0, goalY - 25),
			BackgroundTransparency = 1,
		}, {
			onComplete = function()
				if banner.Parent then
					banner:Destroy()
				end
				if activeBanner == banner then
					activeBanner = nil
				end
			end,
		})
		Debris:AddItem(banner, 0.5)
	end)
end)
