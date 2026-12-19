-- Each generated segment builds one road part. Check the actual output.
local load = newServer({})
local Roads = load("Roads")
local segments = Roads.segments()

check(#segments > 0, "the network produces road segments")
check(#segments <= 1000, "the road network stays within its part budget")
for _, segment in segments do
	local length = (segment.b - segment.a).Magnitude
	check(length > 0 and length < math.huge, segment.roadId .. " has a finite, nonzero segment")
end
