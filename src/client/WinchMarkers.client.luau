--!strict
-- Winch rescue markers (flag winch, C59): a "STUCK TRUCK" tag with distance and a soft outline on every stranded truck the
-- server has spawned in Workspace.Winching, so a rescue job is easy to find. The outline pulse stops under reduced motion.
-- Display only: the server owns the jobs, hooks and pay. The payout toast already comes through NotifyService.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local UiKit = require(script.Parent:WaitForChild("UiKit"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local P = UiKit.PALETTE
local F = UiKit.FONTS

local player = Players.LocalPlayer
local PREFIX = "Stranded_"
local MAX_DISTANCE = 400

local tags: { [Model]: { gui: BillboardGui, label: TextLabel, outline: Highlight } } = {}

local function rootPosition(): Vector3?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root.Position else nil
end

local function mark(model: Model)
	if tags[model] or not model.PrimaryPart then
		return
	end
	local outline = Instance.new("Highlight")
	outline.Name = "StuckOutline"
	outline.FillTransparency = 1
	outline.OutlineColor = Color3.fromRGB(255, 190, 60)
	outline.OutlineTransparency = 0.2
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.Parent = model

	local gui = Instance.new("BillboardGui")
	gui.Name = "StuckTag"
	gui.Adornee = model.PrimaryPart
	gui.AlwaysOnTop = true
	gui.Size = UDim2.fromOffset(150, 46)
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.MaxDistance = MAX_DISTANCE
	gui.Parent = model.PrimaryPart

	local label = Instance.new("TextLabel")
	label.BackgroundColor3 = P.INK
	label.BackgroundTransparency = 0.25
	label.Size = UDim2.fromScale(1, 1)
	label.TextColor3 = Color3.fromRGB(255, 190, 60)
	label.Font = F.BOLD
	label.TextSize = UiKit.fontSize(14)
	label.Text = Strings.t("WINCH_STUCK")
	label.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	tags[model] = { gui = gui, label = label, outline = outline }
end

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
				local studs = math.floor((model.PrimaryPart.Position - here).Magnitude)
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
