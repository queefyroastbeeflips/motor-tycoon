--!strict
-- The one place sprint touches WalkSpeed. Anything else that changes WalkSpeed (carrying a crate or a part) calls
-- Stride.stop first, so it never saves a sprinting speed as the normal one.

local Stride = {}

function Stride.start(humanoid: Humanoid, multiplier: number)
	if humanoid:GetAttribute("SprintBase") == nil then
		humanoid:SetAttribute("SprintBase", humanoid.WalkSpeed)
		humanoid.WalkSpeed *= multiplier
	end
end

function Stride.stop(humanoid: Humanoid)
	local base = humanoid:GetAttribute("SprintBase")
	if typeof(base) == "number" then
		humanoid.WalkSpeed = base
		humanoid:SetAttribute("SprintBase", nil)
	end
end

return Stride
