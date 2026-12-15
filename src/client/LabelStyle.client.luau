--!strict
-- LabelStyle (UI overhaul, signs and typing): the floating labels over wrecks, crates, NPCs and plots were built by a
-- dozen different scripts, so some still had Roblox's default font on a bare black box. This gives every world label
-- the same type and shape as the HUD: Gotham Bold, rounded corners, a little padding, a soft text outline.
-- It only fixes what is still plain, so labels that already chose a font or a colour (titles, rarity tags) keep theirs.
-- Display only: nothing moves and no text changes.
local Workspace = game:GetService("Workspace")

local INK = Color3.fromRGB(24, 28, 36)
local STYLED = "LabelStyled"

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
	if not label.TextScaled and label.TextSize < 14 then
		label.TextSize = 14
	end
	if label.BackgroundTransparency < 0.95 then
		if plainBlack(label.BackgroundColor3) then
			label.BackgroundColor3 = INK
			label.BackgroundTransparency = math.min(label.BackgroundTransparency, 0.15)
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
		label.TextStrokeColor3 = Color3.new(0, 0, 0)
		label.TextStrokeTransparency = 0.6
	end
end

local function consider(object: Instance)
	if object:IsA("BillboardGui") then
		for _, d in object:GetDescendants() do
			if d:IsA("TextLabel") then
				polish(d)
			end
		end
		object.DescendantAdded:Connect(function(d)
			if d:IsA("TextLabel") then
				-- The text and font are often set a moment after the label is parented.
				task.defer(polish, d)
			end
		end)
	end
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
