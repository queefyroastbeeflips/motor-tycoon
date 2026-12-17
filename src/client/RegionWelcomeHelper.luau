--!strict
-- G63: "first visit this session" logic for the region welcome banner. Pure, so it is testable offline.
local RegionWelcomeHelper = {}

-- Returns the banner text when regionName is a place not yet visited, else nil. Marks it visited.
function RegionWelcomeHelper.visit(seen: { [string]: boolean }, regionName: string?): string?
	if type(regionName) ~= "string" or regionName == "" then
		return nil
	end
	if seen[regionName] then
		return nil
	end
	seen[regionName] = true
	return "Welcome to " .. regionName
end

return RegionWelcomeHelper
