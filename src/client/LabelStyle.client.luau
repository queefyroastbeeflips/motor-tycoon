--!strict
-- LabelStyle (UI overhaul, signs and typing): the floating labels over wrecks, crates, NPCs and plots were built by a
-- dozen different scripts, so some still had Roblox's default font on a bare black box. This gives every world label
-- the same type and shape as the HUD: Gotham Bold, rounded corners, a little padding, a soft text outline.
-- It only fixes what is still plain, so labels that already chose a font or a colour (titles, rarity tags) keep theirs.
-- Display only: nothing moves and no text changes (except appending LegacyStars badge when LegacyStars >= 1, G80).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local LegacyHelper = require(script.Parent:WaitForChild("LegacyHelper"))
local Strings = require(script.Parent:WaitForChild("Strings"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local STYLED = "LabelStyled"
local DEFAULT_MAX_DISTANCE = 120
local MAX_WORLD_TEXT_SIZE = 28
local styledInkLabels: { TextLabel } = {}
local styledBorderStrokes: { { stroke: UIStroke, inked: boolean } } = {}
local styledTextEntries: {
	{
		label: TextLabel,
		baseSize: number,
		limit: UITextSizeConstraint?,
		baseMaxSize: number?,
	}
} =
	{}

local function plainBlack(c: Color3): boolean
	return c.R < 0.05 and c.G < 0.05 and c.B < 0.05
end

local function polish(label: TextLabel)
	if label:GetAttribute(STYLED) then
		return
	end
	label:SetAttribute(STYLED, true)
	if label.Font == Enum.Font.SourceSans or label.Font == Enum.Font.Legacy then
		label.Font = Enum.Font.GothamBold
	end
	label.TextWrapped = true
	label.TextTruncate = Enum.TextTruncate.AtEnd
	if not label.TextScaled then
		local baseSize = math.max(UiKit.MIN_BODY_TEXT, label.TextSize)
		label.TextSize = math.min(UiKit.fontSize(MAX_WORLD_TEXT_SIZE), UiKit.fontSize(baseSize))
		table.insert(styledTextEntries, {
			label = label,
			baseSize = baseSize,
		})
	else
		local limit = label:FindFirstChildOfClass("UITextSizeConstraint")
		local baseMax = MAX_WORLD_TEXT_SIZE
		if limit then
			if limit.MinTextSize < UiKit.MIN_BODY_TEXT then
				limit.MinTextSize = UiKit.MIN_BODY_TEXT
			end
			if limit.MaxTextSize < limit.MinTextSize then
				limit.MaxTextSize = UiKit.fontSize(MAX_WORLD_TEXT_SIZE)
			else
				baseMax = math.clamp(limit.MaxTextSize, UiKit.MIN_BODY_TEXT, MAX_WORLD_TEXT_SIZE)
				limit.MaxTextSize = UiKit.fontSize(baseMax)
			end
		else
			local added = Instance.new("UITextSizeConstraint")
			added.MinTextSize = UiKit.MIN_BODY_TEXT
			added.MaxTextSize = UiKit.fontSize(MAX_WORLD_TEXT_SIZE)
			added.Parent = label
			limit = added
		end
		table.insert(styledTextEntries, {
			label = label,
			baseSize = UiKit.MIN_BODY_TEXT,
			limit = limit,
			baseMaxSize = baseMax,
		})
	end
	if label.BackgroundTransparency < 0.95 then
		local isInked = plainBlack(label.BackgroundColor3)
		if isInked then
			label.BackgroundColor3 = UiKit.PALETTE.INK
			label.BackgroundTransparency = math.min(label.BackgroundTransparency, 0.15)
			if plainBlack(label.TextColor3) then
				label.TextColor3 = UiKit.PALETTE.TEXT
			end
			table.insert(styledInkLabels, label)
		end
		if not label:FindFirstChildOfClass("UIStroke") then
			local pal = UiKit.PALETTE
			local borderStroke = Instance.new("UIStroke")
			borderStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			borderStroke.Thickness = 1.2
			borderStroke.Transparency = 0.2
			borderStroke.Color = if isInked then pal.GOLD else pal.TEXT
			borderStroke.Parent = label
			table.insert(styledBorderStrokes, { stroke = borderStroke, inked = isInked })
		end
		if not label:FindFirstChildOfClass("UICorner") then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 8)
			corner.Parent = label
		end
		if not label:FindFirstChildOfClass("UIPadding") then
			local pad = Instance.new("UIPadding")
			pad.PaddingLeft = UDim.new(0, 4)
			pad.PaddingRight = UDim.new(0, 4)
			pad.PaddingTop = UDim.new(0, 2)
			pad.PaddingBottom = UDim.new(0, 2)
			pad.Parent = label
		end
	end
	if label.TextStrokeTransparency > 0.6 then
		label.TextStrokeColor3 = UiKit.PALETTE.INK
		label.TextStrokeTransparency = 0.6
	end
end

local function applyTextScale()
	local maxCap = UiKit.fontSize(MAX_WORLD_TEXT_SIZE)
	for i = #styledTextEntries, 1, -1 do
		local entry = styledTextEntries[i]
		local lbl = entry.label
		if not lbl.Parent then
			table.remove(styledTextEntries, i)
		elseif entry.limit then
			entry.limit.MinTextSize = UiKit.MIN_BODY_TEXT
			entry.limit.MaxTextSize = math.min(
				maxCap,
				math.max(
					UiKit.MIN_BODY_TEXT,
					UiKit.fontSize(entry.baseMaxSize or MAX_WORLD_TEXT_SIZE)
				)
			)
		elseif not lbl.TextScaled then
			lbl.TextSize =
				math.min(maxCap, math.max(UiKit.MIN_BODY_TEXT, UiKit.fontSize(entry.baseSize)))
		end
	end
end

GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

local function applyPalette()
	local pal = UiKit.PALETTE
	for i = #styledInkLabels, 1, -1 do
		local lbl = styledInkLabels[i]
		if lbl.Parent then
			lbl.BackgroundColor3 = pal.INK
			if lbl.TextStrokeTransparency <= 0.61 then
				lbl.TextStrokeColor3 = pal.INK
			end
		else
			table.remove(styledInkLabels, i)
		end
	end
	for i = #styledBorderStrokes, 1, -1 do
		local entry = styledBorderStrokes[i]
		if entry.stroke.Parent then
			entry.stroke.Color = if entry.inked then pal.GOLD else pal.TEXT
		else
			table.remove(styledBorderStrokes, i)
		end
	end
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

local function baseTextOf(label: TextLabel): string
	local stored = label:GetAttribute("BaseLabelText")
	if typeof(stored) == "string" then
		return stored
	end
	label:SetAttribute("BaseLabelText", label.Text)
	return label.Text
end

local function findPlayerByDisplayName(displayName: string): Player?
	for _, p in Players:GetPlayers() do
		if p.DisplayName == displayName or p.Name == displayName then
			return p
		end
	end
	return nil
end

local function findOwnerUserId(inst: Instance): number?
	local cur: Instance? = inst
	while cur and cur ~= Workspace do
		local uid = cur:GetAttribute("OwnerUserId")
		if typeof(uid) == "number" then
			return uid
		end
		cur = cur.Parent
	end
	return nil
end

local function refreshLegacyLabelsForPlayer(target: Player)
	local stars = target:GetAttribute("LegacyStars")
	-- 1. Character overhead TitleTag nameplate
	local char = target.Character
	local head = if char then char:FindFirstChild("Head") else nil
	local tag = if head then head:FindFirstChild("TitleTag") else nil
	if tag and tag:IsA("BillboardGui") then
		for _, d in tag:GetChildren() do
			if d:IsA("TextLabel") then
				local base = baseTextOf(d)
				if base == target.DisplayName or base == target.Name then
					d.Text = LegacyHelper.formatNameplate(base, stars)
					break
				end
			end
		end
	end
	-- 2. Yard owner sign inside any owned plot in Workspace
	local yardSuffix = Strings.t("PLOT_YARD_SUFFIX")
	for _, d in Workspace:GetDescendants() do
		if d:IsA("BillboardGui") and d.Name ~= "TitleTag" then
			local uid = findOwnerUserId(d)
			if uid == target.UserId then
				local lbl = d:FindFirstChildWhichIsA("TextLabel")
				if lbl then
					local base = baseTextOf(lbl)
					if string.sub(base, -#yardSuffix) == yardSuffix then
						lbl.Text = LegacyHelper.formatYardSign(base, stars)
					end
				end
			end
		end
	end
end

local function refreshLegacyBillboard(gui: BillboardGui)
	if gui.Name == "TitleTag" then
		local char = gui.Parent and gui.Parent.Parent
		local p = if char then Players:GetPlayerFromCharacter(char) else nil
		if p then
			refreshLegacyLabelsForPlayer(p)
			return
		end
		local lbl = gui:FindFirstChildWhichIsA("TextLabel")
		if lbl then
			local base = baseTextOf(lbl)
			local owner = findPlayerByDisplayName(base)
			if owner then
				lbl.Text = LegacyHelper.formatNameplate(base, owner:GetAttribute("LegacyStars"))
			end
		end
		return
	end
	local uid = findOwnerUserId(gui)
	if uid then
		local owner = Players:GetPlayerByUserId(uid)
		local lbl = gui:FindFirstChildWhichIsA("TextLabel")
		if owner and lbl then
			local base = baseTextOf(lbl)
			local yardSuffix = Strings.t("PLOT_YARD_SUFFIX")
			if string.sub(base, -#yardSuffix) == yardSuffix then
				lbl.Text = LegacyHelper.formatYardSign(base, owner:GetAttribute("LegacyStars"))
			end
		end
	end
end

local function consider(object: Instance)
	if object:IsA("BillboardGui") then
		if object.MaxDistance <= 0 or object.MaxDistance == math.huge then
			object.MaxDistance = DEFAULT_MAX_DISTANCE
		end
		for _, d in object:GetDescendants() do
			if d:IsA("TextLabel") then
				polish(d)
			end
		end
		refreshLegacyBillboard(object)
		object.DescendantAdded:Connect(function(d)
			if d:IsA("TextLabel") then
				-- The text and font are often set a moment after the label is parented.
				task.defer(function()
					polish(d)
					refreshLegacyBillboard(object)
				end)
			end
		end)
	end
end

local function watchPlayerLegacy(p: Player)
	p:GetAttributeChangedSignal("LegacyStars"):Connect(function()
		refreshLegacyLabelsForPlayer(p)
	end)
	p.CharacterAdded:Connect(function()
		task.defer(refreshLegacyLabelsForPlayer, p)
	end)
	refreshLegacyLabelsForPlayer(p)
end

Players.PlayerAdded:Connect(watchPlayerLegacy)
for _, p in Players:GetPlayers() do
	watchPlayerLegacy(p)
end

Workspace.DescendantAdded:Connect(function(d)
	if d:IsA("BillboardGui") then
		task.defer(consider, d)
	end
end)
for _, d in Workspace:GetDescendants() do
	if d:IsA("BillboardGui") then
		consider(d)
	end
end
