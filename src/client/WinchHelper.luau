--!strict
-- C168: pure text for the winch panel. The server sends only studs left; the client remembers the first value of a pull.
local WinchHelper = {}

-- 0..100, how much of the rope has been reeled in. start is the studs left when the pull began.
function WinchHelper.percent(start: number?, left: number?): number
	local s = tonumber(start) or 0
	local l = tonumber(left) or 0
	if s <= 0 then
		return 0
	end
	return math.clamp(math.floor((1 - l / s) * 100 + 0.5), 0, 100)
end

function WinchHelper.title(cable: string, start: number?, left: number?): string
	return string.format(
		"%s  -  %d studs to go (%d%%)",
		cable,
		math.max(0, math.floor(tonumber(left) or 0)),
		WinchHelper.percent(start, left)
	)
end

return WinchHelper
