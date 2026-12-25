--!strict
-- Client FX player (G22): renders Config/Fx presets in-world with Debris cleanup and low-end device scaling.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FxConfig = require(Shared:WaitForChild("Config"):WaitForChild("Fx"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))
local Motion = require(script.Parent:WaitForChild("Motion"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer

local FxPlayer = {}

export type PlayOptions = {
	scale: number?,
	amount: number?,
	text: string?,
	colorOverride: Color3?,
	force: boolean?,
}

local DEBOUNCE_NORMAL = 0.08
local DEBOUNCE_REDUCED = 0.22
local MAX_ANCHORS_NORMAL = 18
local MAX_ANCHORS_REDUCED = 8
local lastPresetPlayAt: { [string]: number } = {}
local activeAnchors: { Part } = {}

local function settingsState(): (boolean, boolean)
	local lowGraphics = Settings.get(player, "lowGraphics") == true
	local reducedMotion = Motion.isReduced(player)
	return lowGraphics, reducedMotion
end

function FxPlayer.quality(): (boolean, boolean, number)
	local lowGraphics, reducedMotion = settingsState()
	return lowGraphics, reducedMotion, FxConfig.qualityMultiplier(lowGraphics, reducedMotion)
end

function FxPlayer.emitCountFor(id: string, scale: number?): number
	local lowGraphics, reducedMotion = settingsState()
	return FxConfig.emitCount(id, lowGraphics, reducedMotion, scale)
end

local function resolvePosition(target: Vector3 | Instance | nil): Vector3?
	if typeof(target) == "Vector3" then
		return target
	elseif typeof(target) == "Instance" then
		if target:IsA("Model") then
			return target:GetPivot().Position
		elseif target:IsA("BasePart") then
			return target.Position
		elseif target:IsA("Attachment") then
			return target.WorldPosition
		end
	end
	local char = player and player.Character
	if char then
		local root = char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			return root.Position
		end
		return char:GetPivot().Position
	end
	return nil
end

local function removeAnchorRef(part: Part)
	for i = #activeAnchors, 1, -1 do
		if activeAnchors[i] == part then
			table.remove(activeAnchors, i)
		end
	end
end

local function spawnAnchor(pos: Vector3, ttl: number, maxAnchors: number): Part
	while #activeAnchors >= maxAnchors do
		local oldest = table.remove(activeAnchors, 1)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end
	local part = Instance.new("Part")
	part.Name = "MotorFxAnchor"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = pos
	part.Parent = Workspace
	table.insert(activeAnchors, part)
	local ancestryConn: RBXScriptConnection? = nil
	if part.AncestryChanged then
		ancestryConn = part.AncestryChanged:Connect(function(_, parent)
			if not parent then
				removeAnchorRef(part)
				if ancestryConn then
					ancestryConn:Disconnect()
					ancestryConn = nil
				end
			end
		end)
	end
	Debris:AddItem(part, ttl)
	task.delay(ttl + 0.05, function()
		removeAnchorRef(part)
		if ancestryConn then
			ancestryConn:Disconnect()
			ancestryConn = nil
		end
		if part.Parent then
			part:Destroy()
		end
	end)
	return part
end

local function spawnMoneyBillboard(anchor: Part, labelText: string, reducedMotion: boolean)
	local scale = UiKit.textScale()
	local gui = Instance.new("BillboardGui")
	gui.Name = "MoneyPopGui"
	gui.Size = UDim2.fromOffset(math.ceil(140 * scale), math.ceil(36 * scale))
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.MaxDistance = 80
	gui.AlwaysOnTop = true
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = UiKit.FONTS.TITLE
	label.TextSize = UiKit.fontSize(20)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextColor3 = UiKit.PALETTE.GOLD
	label.TextStrokeTransparency = 0.25
	label.TextStrokeColor3 = UiKit.PALETTE.INK
	label.Text = labelText
	label.Parent = gui

	if not reducedMotion and TweenInfo then
		Motion.tween(
			gui,
			TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ StudsOffset = Vector3.new(0, 5.2, 0) }
		)
		Motion.tween(
			label,
			TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ TextTransparency = 1, TextStrokeTransparency = 1 }
		)
	end
end

function FxPlayer.play(
	presetId: string,
	target: Vector3 | Instance | nil,
	options: PlayOptions?
): number
	local preset = FxConfig.get(presetId)
	if not preset then
		return 0
	end
	local lowGraphics, reducedMotion = settingsState()
	local now = os.clock()
	local minGap = if lowGraphics or reducedMotion then DEBOUNCE_REDUCED else DEBOUNCE_NORMAL
	local prevAt = lastPresetPlayAt[presetId]
	if not (options and options.force) and prevAt ~= nil and (now - prevAt) < minGap then
		return 0
	end
	local scale = if options then options.scale else nil
	local count = FxConfig.emitCount(presetId, lowGraphics, reducedMotion, scale)
	if count <= 0 then
		return 0
	end
	local pos = resolvePosition(target)
	if not pos then
		return 0
	end
	lastPresetPlayAt[presetId] = now

	local ttl = math.max(1.2, preset.lifetimeMax + 0.5)
	local maxAnchors = if lowGraphics or reducedMotion
		then MAX_ANCHORS_REDUCED
		else MAX_ANCHORS_NORMAL
	local anchor = spawnAnchor(pos, ttl, maxAnchors)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	if NumberRange then
		emitter.Lifetime = NumberRange.new(preset.lifetimeMin, preset.lifetimeMax)
		emitter.Speed = NumberRange.new(preset.speedMin, preset.speedMax)
	end
	emitter.SpreadAngle = Vector2.new(preset.spread, preset.spread)
	if NumberSequence then
		emitter.Size = NumberSequence.new(preset.sizeStart, preset.sizeEnd)
	end
	local primary = if options and options.colorOverride
		then options.colorOverride
		else preset.color
	local secondary = preset.secondaryColor or primary
	if ColorSequence then
		emitter.Color = ColorSequence.new(primary, secondary)
	end
	emitter.LightEmission = preset.lightEmission
	emitter.Parent = anchor
	Motion.emit(emitter, count, { player = player, alreadyScaled = true })

	if preset.kind == "popup" then
		local text = if options and options.text
			then options.text
			elseif options and typeof(options.amount) == "number" then string.format(
				"+$%d",
				math.round(options.amount)
			)
			else "+$"
		spawnMoneyBillboard(anchor, text, reducedMotion)
	end

	return count
end

local activeBeam: Beam? = nil
local activeAtt0: Attachment? = nil
local activeAtt1: Attachment? = nil

function FxPlayer.clearTowBeam()
	if activeBeam then
		activeBeam:Destroy()
		activeBeam = nil
	end
	if activeAtt0 then
		activeAtt0:Destroy()
		activeAtt0 = nil
	end
	if activeAtt1 then
		activeAtt1:Destroy()
		activeAtt1 = nil
	end
end

function FxPlayer.setTowBeam(
	partA: BasePart?,
	partB: BasePart?,
	tensionRatio: number?,
	overload: boolean?
)
	if
		not partA
		or not partB
		or not partA:IsDescendantOf(Workspace)
		or not partB:IsDescendantOf(Workspace)
	then
		FxPlayer.clearTowBeam()
		return
	end
	local count = FxPlayer.emitCountFor("towBeam")
	if count <= 0 then
		FxPlayer.clearTowBeam()
		return
	end
	local preset = FxConfig.PRESETS.towBeam
	local ratio = if typeof(tensionRatio) == "number" then math.clamp(tensionRatio, 0, 1) else 0
	local color = FxConfig.towBeamColor(ratio, overload)

	if not activeAtt0 or activeAtt0.Parent ~= partA then
		if activeAtt0 then
			activeAtt0:Destroy()
		end
		local att0 = Instance.new("Attachment")
		att0.Name = "MotorFxTowA"
		att0.Position = Vector3.new(0, 0, partA.Size.Z * 0.5)
		att0.Parent = partA
		activeAtt0 = att0
	end
	if not activeAtt1 or activeAtt1.Parent ~= partB then
		if activeAtt1 then
			activeAtt1:Destroy()
		end
		local att1 = Instance.new("Attachment")
		att1.Name = "MotorFxTowB"
		att1.Position = Vector3.zero
		att1.Parent = partB
		activeAtt1 = att1
	end
	if not activeBeam or not activeBeam.Parent then
		local beam = Instance.new("Beam")
		beam.Name = "MotorFxTowBeam"
		beam.FaceCamera = true
		beam.Segments = 8
		if NumberSequence then
			beam.Transparency = NumberSequence.new(0.25)
		end
		beam.Parent = Workspace
		activeBeam = beam
	end

	local beam = activeBeam :: Beam
	beam.Attachment0 = activeAtt0
	beam.Attachment1 = activeAtt1
	local width = (preset.beamWidth or 0.36) * (1 + ratio * 0.45)
	beam.Width0 = width
	beam.Width1 = width * 0.75
	beam.LightEmission = preset.lightEmission
	if ColorSequence then
		beam.Color = ColorSequence.new(color)
	end
end

function FxPlayer.activeAnchorCount(): number
	return #activeAnchors
end

function FxPlayer.resetCooldowns()
	table.clear(lastPresetPlayAt)
end

function FxPlayer.clearAll()
	for i = #activeAnchors, 1, -1 do
		local anchor = table.remove(activeAnchors, i)
		if anchor and anchor.Parent then
			anchor:Destroy()
		end
	end
	table.clear(lastPresetPlayAt)
	FxPlayer.clearTowBeam()
end

if player then
	local function purgeOnRestrictive()
		local lowGraphics, reducedMotion = settingsState()
		if lowGraphics or reducedMotion then
			FxPlayer.clearAll()
		end
	end
	player:GetAttributeChangedSignal("ReducedMotion"):Connect(purgeOnRestrictive)
	player:GetAttributeChangedSignal(Settings.ATTR .. "lowGraphics"):Connect(purgeOnRestrictive)
end

return FxPlayer
