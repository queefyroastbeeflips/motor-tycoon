--!strict
-- C94 free cosmetic track (flag cosmeticTrack): play-earned paints only. No paid path, no randomness.
-- Each rung unlocks a discovery key that Config/Paint already checks (requiresDiscovery).
local CosmeticTrack = {}

export type Rung = { id: string, text: string, stat: string, need: number, discovery: string }

CosmeticTrack.RUNGS = {
	{
		id = "r1",
		text = "Earn $25,000 in total sales",
		stat = "totalEarned",
		need = 25000,
		discovery = "track_slate",
	},
	{
		id = "r2",
		text = "Rescue 10 stuck vehicles",
		stat = "rescues",
		need = 10,
		discovery = "track_ember",
	},
	{
		id = "r3",
		text = "Earn $500,000 in total sales",
		stat = "totalEarned",
		need = 500000,
		discovery = "track_royal",
	},
} :: { Rung }

-- Rungs reached by these stats that are not yet unlocked. Pure; the service writes the discoveries.
function CosmeticTrack.newlyEarned(
	stats: { [string]: any },
	discoveries: { [string]: boolean }
): { Rung }
	local out: { Rung } = {}
	for _, r in CosmeticTrack.RUNGS do
		local v = stats[r.stat]
		if type(v) == "number" and v >= r.need and not discoveries[r.discovery] then
			table.insert(out, r)
		end
	end
	return out
end

-- C159: display line for the next rung not yet unlocked, "Next paint: <text> (have/need)"; "" when all are unlocked.
function CosmeticTrack.nextLine(
	stats: { [string]: any },
	discoveries: { [string]: boolean }
): string
	for _, r in CosmeticTrack.RUNGS do
		if not discoveries[r.discovery] then
			local v = stats[r.stat]
			local have = if type(v) == "number" then math.min(math.floor(v), r.need) else 0
			return ("Next paint: %s (%s/%s)"):format(r.text, tostring(have), tostring(r.need))
		end
	end
	return ""
end

return CosmeticTrack
