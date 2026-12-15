--!strict
-- Pure client helpers for tutorial step ordering and highlight outlines (G45).
-- Kept free of Roblox runtime waits so unit tests can verify step ordering,
-- outline pulse curves, and reduced-motion behavior offline.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Guide = require(Shared:WaitForChild("Config"):WaitForChild("Guide"))

local GuideHelper = {}

export type OutlinePulse = {
	thickness: number,
	transparency: number,
	ringScale: number,
}

local DEFAULT_HIGHLIGHT_COLOR = Color3.fromRGB(255, 205, 60)
local DEFAULT_BASE_THICKNESS = 2
local REDUCED_TRANSPARENCY = 0.08
local REDUCED_RING_SCALE = 1.0
local MIN_RING_SCALE = 0.92
local MAX_RING_SCALE = 1.12

-- Returns tutorial steps from Config/Guide.STEPS in monotonic 1..N order.
function GuideHelper.orderedSteps(): { Guide.TutorialStep }
	local out: { Guide.TutorialStep } = {}
	for i = 1, #Guide.STEPS do
		table.insert(out, Guide.STEPS[i])
	end
	return out
end

-- Returns the total number of configured tutorial steps.
function GuideHelper.stepCount(): number
	return #Guide.STEPS
end

-- Returns the tutorial step at `index`, clamping invalid or out-of-range indices safely.
function GuideHelper.stepByIndex(index: number): Guide.TutorialStep?
	local total = #Guide.STEPS
	if total == 0 then
		return nil
	end
	local safeIndex = if typeof(index) == "number" and index == index
		then math.clamp(math.floor(index), 1, total)
		else 1
	return Guide.STEPS[safeIndex]
end

-- Returns the 1-based step index matching `id`, or nil when not found.
function GuideHelper.stepIndexById(id: string?): number?
	if typeof(id) ~= "string" or id == "" then
		return nil
	end
	for i = 1, #Guide.STEPS do
		if Guide.STEPS[i].id == id then
			return i
		end
	end
	return nil
end

-- Advances from `currentId` to the next step id, returning nil at completion or for unknown ids.
function GuideHelper.nextStepId(currentId: string?): string?
	local idx = GuideHelper.stepIndexById(currentId)
	if idx == nil then
		return nil
	end
	local nextStep = Guide.STEPS[idx + 1]
	return if nextStep then nextStep.id else nil
end

-- Returns first-15-minute session cards from Config/Guide.FIRST_15_CARDS in monotonic 1..N order.
function GuideHelper.orderedCards(): { Guide.SessionCard }
	local out: { Guide.SessionCard } = {}
	for i = 1, #Guide.FIRST_15_CARDS do
		table.insert(out, Guide.FIRST_15_CARDS[i])
	end
	return out
end

-- Returns the total number of configured session cards.
function GuideHelper.cardCount(): number
	return #Guide.FIRST_15_CARDS
end

-- Returns the session card at `index`, clamping invalid or out-of-range indices safely.
function GuideHelper.cardByIndex(index: number): Guide.SessionCard?
	local total = #Guide.FIRST_15_CARDS
	if total == 0 then
		return nil
	end
	local safeIndex = if typeof(index) == "number" and index == index
		then math.clamp(math.floor(index), 1, total)
		else 1
	return Guide.FIRST_15_CARDS[safeIndex]
end

-- Returns the 1-based card index matching `id`, or nil when not found.
function GuideHelper.cardIndexById(id: string?): number?
	if typeof(id) ~= "string" or id == "" then
		return nil
	end
	for i = 1, #Guide.FIRST_15_CARDS do
		if Guide.FIRST_15_CARDS[i].id == id then
			return i
		end
	end
	return nil
end

-- Computes outline thickness, transparency, and world-ring scale for a tutorial highlight.
function GuideHelper.outlinePulse(
	elapsed: number,
	reducedMotion: boolean,
	baseThickness: number?
): OutlinePulse
	local base = if typeof(baseThickness) == "number"
			and baseThickness == baseThickness
			and baseThickness > 0
		then baseThickness
		else DEFAULT_BASE_THICKNESS
	if reducedMotion then
		return {
			thickness = base,
			transparency = REDUCED_TRANSPARENCY,
			ringScale = REDUCED_RING_SCALE,
		}
	end
	local t = if typeof(elapsed) == "number" and elapsed == elapsed then elapsed else 0
	local wave = 0.5 + 0.5 * math.sin(t * 3.5)
	local thickness = base + wave * 1.5
	local transparency = math.clamp(0.06 + (1 - wave) * 0.28, 0.06, 0.34)
	local ringScale = math.clamp(
		MIN_RING_SCALE + wave * (MAX_RING_SCALE - MIN_RING_SCALE),
		MIN_RING_SCALE,
		MAX_RING_SCALE
	)
	return {
		thickness = thickness,
		transparency = transparency,
		ringScale = ringScale,
	}
end

-- Applies outline pulse properties onto an existing UIStroke safely.
function GuideHelper.syncOutline(
	stroke: UIStroke?,
	elapsed: number,
	reducedMotion: boolean,
	color: Color3?,
	baseThickness: number?
): OutlinePulse?
	if stroke == nil then
		return nil
	end
	local pulse = GuideHelper.outlinePulse(elapsed, reducedMotion, baseThickness)
	stroke.Thickness = pulse.thickness
	stroke.Transparency = pulse.transparency
	if color ~= nil then
		stroke.Color = color
	end
	return pulse
end

local function resolveTargetStroke(target: any): UIStroke?
	if typeof(target) == "Instance" then
		if target:IsA("UIStroke") then
			return target :: UIStroke
		end
		local named = target:FindFirstChild("GuideHighlightStroke")
		if named and named:IsA("UIStroke") then
			return named :: UIStroke
		end
		local existing = target:FindFirstChildOfClass("UIStroke")
		if existing and existing:IsA("UIStroke") then
			return existing :: UIStroke
		end
		local created = Instance.new("UIStroke")
		created.Name = "GuideHighlightStroke"
		created.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		created.Parent = target
		return created
	elseif typeof(target) == "table" then
		if target.ClassName == "UIStroke" then
			return target :: UIStroke
		end
		if typeof(target.FindFirstChild) == "function" then
			local named = target:FindFirstChild("GuideHighlightStroke")
			if named then
				return named :: UIStroke
			end
		end
		if typeof(target.FindFirstChildOfClass) == "function" then
			local existing = target:FindFirstChildOfClass("UIStroke")
			if existing then
				return existing :: UIStroke
			end
		end
		local created = Instance.new("UIStroke")
		created.Name = "GuideHighlightStroke"
		created.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local createdAny: any = created
		createdAny.Parent = target
		return createdAny
	end
	return nil
end

-- Highlights a GuiObject or UIStroke target cleanly, returning nil safely when target == nil.
function GuideHelper.highlightTarget(
	target: (GuiObject | Instance)?,
	reducedMotion: boolean,
	color: Color3?,
	elapsed: number?,
	baseThickness: number?
): UIStroke?
	if target == nil then
		return nil
	end
	local stroke = resolveTargetStroke(target)
	if stroke == nil then
		return nil
	end
	local useColor = if color ~= nil then color else DEFAULT_HIGHLIGHT_COLOR
	GuideHelper.syncOutline(stroke, elapsed or 0, reducedMotion, useColor, baseThickness)
	return stroke
end

return GuideHelper
