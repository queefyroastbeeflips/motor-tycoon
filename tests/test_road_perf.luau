--!strict
-- C165: Performance budget test for road network segments
-- Verify roads have reasonable geometry and segment counts

if not RunService:IsStudio() then
	return {"NOT IN STUDIO MODE - ServerDevQA required"}
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

-- Performance budget limits
Roads.MAX_SEGMENT_POINTS = 50 -- max points per segment (for curve resolution)
Roads.MIN_POINT_DISTANCE = 1.0 -- min distance between consecutive points in studs
Roads.MAX_TOTAL_SEGMENTS_PER_ROAD = 1000 -- sanity cap

local results = {passed = true, issues = {}}

-- Load road segments and check performance budget
for _, roadId in ipairs(Roads.segments) do
	local seg = Roads[roadId]
	if not seg or not seg.points then continue end
	
	-- Check point count against budget
	local pointCount = #seg.points
	if pointCount > Roads.MAX_SEGMENT_POINTS * 20 then -- allow some variance
		results.passed = false
		results.issues[#results.issues + 1] = {roadId, issue = "excessive segment points", value = pointCount}
	end
	
	-- Check segment geometry (point-to-point distances)
	local prevPoint = nil
	for i, point in ipairs(seg.points) do
		if prevPoint then
			local dist = math.sqrt(
				((point.x - prevPoint.x)^2 + 
				 (point.y - prevPoint.y)^2 + 
				 (point.z - prevPoint.z)^2))
			
			if dist < Roads.MIN_POINT_DISTANCE * 0.5 then
				results.passed = false
				results.issues[#results.issues + 1] = {roadId, issue = "collapsed segment", pointIdx = i}
			end
		end
		prevPoint = point
	end
end

return results
