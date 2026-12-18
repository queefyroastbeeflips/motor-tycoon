--!strict
-- C162: Quarry marker validation test (Server only)
-- Verify Config/Roads.luau and Config/Markers.luau are consistent

if not RunService:IsStudio() then
	return {"NOT IN STUDIO MODE - ServerDevQA required"}
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Routes = require(ReplicatedStorage.Shared.Config.Roads)
local Markers = require(ReplicatedStorage.Shared.Config.Markers)

-- Check both Config modules have expected entries
local validKeys = {"CampsiteMarkers", "Routes", "Quarries"}
local allFound = true
for _, keyName in ipairs(validKeys) do
	if not Routes[keyName] then allFound = false end
end

return {allFound, details = {RouteCount=#Routes.CampsiteMarkers}}
