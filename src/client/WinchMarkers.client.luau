--!strict
-- Winch rescue markers (flag winch, C59): a "STUCK TRUCK" tag with distance and a soft outline on every stranded truck the
-- server has spawned in Workspace.Winching, so a rescue job is easy to find. The outline pulse stops under reduced motion.
-- Display only: the server owns the jobs, hooks and pay. The payout toast already comes through NotifyService.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local F = UiKit.FONTS

local player = Players.LocalPlayer
local PREFIX = "Stranded_"
local MAX_DISTANCE = 400
local BASE_TAG_WIDTH = 164
local BASE_TAG_HEIGHT = 56

local tags: {
	[Model]: {
		gui: BillboardGui,
		label: TextLabel,
		limit: UITextSizeConstraint,
		stroke: UIStroke,
		outline: Highlight,
	},
} =
	{}

local function tagPixelSize(): UDim2
	local scale = math.clamp(UiKit.textScale(), 1, 1.4)
	return UDim2.fromOffset(math.ceil(BASE_TAG_WIDTH * scale), math.ceil(BASE_TAG_HEIGHT * scale))
end

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function mark(model: Model)
	if tags[model] or not model.PrimaryPart then
		return
	end
	local pal = UiKit.PALETTE
	local outline = Instance.new("Highlight")
	outline.Name = "StuckOutline"
	outline.FillTransparency = 1
	outline.OutlineColor = pal.GOLD
	outline.OutlineTransparency = 0.2
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.Parent = model

	local gui = Instance.new("BillboardGui")
	gui.Name = "StuckTag"
	gui.Adornee = model.PrimaryPart
	gui.AlwaysOnTop = true
	gui.Size = tagPixelSize()
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.MaxDistance = MAX_DISTANCE
	gui.Parent = model.PrimaryPart

	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = pal.INK
	label.BackgroundTransparency = 0.25
	label.Size = UDim2.fromScale(1, 1)
	label.TextColor3 = pal.GOLD
	label.Font = F.BOLD
	label.TextWrapped = true
	label.TextScaled = true
	label.TextSize = UiKit.fontSize(UiKit.MIN_BODY_TEXT)
	label.Text = Strings.t("WINCH_STUCK")
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = label
	local limit = Instance.new("UITextSizeConstraint")
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.MaxTextSize = UiKit.fontSize(UiKit.TYPE_SCALE.HEADING)
	limit.Parent = label
	label.TextTruncate = Enum.TextTruncate.AtEnd
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = pal.GOLD
	stroke.Thickness = 1.5
	stroke.Transparency = 0.15
	stroke.Parent = label

	tags[model] = { gui = gui, label = label, limit = limit, stroke = stroke, outline = outline }
end

local function applyTextScale()
	local size = tagPixelSize()
	local textPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.MIN_BODY_TEXT))
	local maxPx = math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(UiKit.TYPE_SCALE.HEADING))
	for _, tag in tags do
		tag.gui.Size = size
		tag.label.TextSize = textPx
		tag.limit.MinTextSize = UiKit.MIN_BODY_TEXT
		tag.limit.MaxTextSize = maxPx
	end
end

GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function applyPalette()
	local pal = UiKit.PALETTE
	for _, tag in tags do
		tag.outline.OutlineColor = pal.GOLD
		tag.label.BackgroundColor3 = pal.INK
		tag.label.TextColor3 = pal.GOLD
		tag.stroke.Color = pal.GOLD
	end
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

local function watch(folder: Instance)
	for _, child in folder:GetChildren() do
		if child:IsA("Model") and string.sub(child.Name, 1, #PREFIX) == PREFIX then
			mark(child)
		end
	end
end

local function on(): boolean
	return ReplicatedStorage:GetAttribute("WinchActive") == true
end

local function refreshAll()
	local folder = Workspace:FindFirstChild("Winching")
	if on() and folder then
		watch(folder)
	else
		for model, tag in tags do
			tag.gui:Destroy()
			tag.outline:Destroy()
			tags[model] = nil
		end
	end
end

ReplicatedStorage:GetAttributeChangedSignal("WinchActive"):Connect(refreshAll)
Workspace.ChildAdded:Connect(function(child)
	if child.Name == "Winching" then
		child.ChildAdded:Connect(refreshAll)
		refreshAll()
	end
end)
local existing = Workspace:FindFirstChild("Winching")
if existing then
	existing.ChildAdded:Connect(refreshAll)
end
refreshAll()

local clock = 0
RunService.Heartbeat:Connect(function(dt: number)
	clock += dt
	if clock < 0.25 then
		return
	end
	clock = 0
	local here = rootPosition()
	local reduced = Motion.isReduced(player)
	for model, tag in tags do
		if not model.Parent or not model.PrimaryPart then
			tag.gui:Destroy()
			tag.outline:Destroy()
			tags[model] = nil
		else
			if here then
				local studs = math.max(0, math.floor((model.PrimaryPart.Position - here).Magnitude))
				tag.label.Text = Strings.t("WINCH_STUCK")
					.. "\n"
					.. Strings.fmt("WINCH_STUCK_DIST", studs)
			end
			tag.outline.OutlineTransparency = if reduced
				then 0.2
				else 0.2 + 0.3 * math.abs(math.sin(os.clock() * 3))
		end
	end
end)
