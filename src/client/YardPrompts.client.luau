--!strict
-- The Yard Office has up to five prompts. Stacked in one column they run off a short phone screen and under the
-- top button row, so on phones they sit in two columns, at the office and below it. Local change only: UIOffset set
-- here does not replicate. In UIOffset a negative Y is lower on the screen.
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local SPOTS: { [string]: Vector2 } = {
	ProximityPrompt = Vector2.new(-125, 0), -- "Go to my yard"
	ExpandPrompt = Vector2.new(125, 0),
	VisitPrompt = Vector2.new(-125, -72),
	VisitToggle = Vector2.new(125, -72),
	AccessPrompt = Vector2.new(0, -144),
}

local camera = Workspace.CurrentCamera
local original: { [ProximityPrompt]: Vector2 } = {}

local function compact(): boolean
	return UserInputService.TouchEnabled and camera.ViewportSize.Y < 500
end

local function place(prompt: ProximityPrompt)
	local spot = SPOTS[prompt.Name]
	if spot then
		prompt.UIOffset = if compact() then spot else original[prompt]
	end
end

local function watch(item: Instance)
	if item:IsA("ProximityPrompt") and item.Parent and item.Parent.Name == "YardOffice" then
		original[item] = item.UIOffset
		item.Destroying:Connect(function()
			original[item] = nil
		end)
		place(item)
	end
end

Workspace.DescendantAdded:Connect(watch)
for _, item in Workspace:GetDescendants() do
	watch(item)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	for prompt in original do
		place(prompt)
	end
end)
