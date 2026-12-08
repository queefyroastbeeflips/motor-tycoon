--!strict
-- RegionGateways (map lane art pass): an arch over the road where it crosses into a region, so driving into Pine
-- Ridge or the Ironworks feels like arriving somewhere. Two pillars beside the road, a beam with a neon accent strip
-- and the region name on both faces. Everything is decor (no collide, no query, no shadow), so nothing can snag a
-- truck, and it skips elevated roads (bridges), dirt tracks, the town and secret regions. One gateway per region per
-- 150 studs of road. Placed under Map.Props.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local RegionGateways = {}

-- The frontier regions are entered by dirt roads; these are the ones that count as a front door.
local ENTRY_TRACKS: { [string]: boolean } = {
	QuarryRoad = true,
	SmokeyRoad = true,
	WidowmakerPass = true,
	BogRoad = true,
	ColdRoad = true,
	DustMain = true,
}

local STEEL = Color3.fromRGB(110, 114, 122)
local DARK = Color3.fromRGB(34, 36, 42)
local WHITE = Color3.fromRGB(246, 246, 240)

local function gateway(
	parent: Instance,
	at: Vector3,
	tangent: Vector3,
	halfSpan: number,
	region: Regions.Region,
	rise: number
)
	local n = Vector3.new(-tangent.Z, 0, tangent.X)
	local look = at + tangent
	local accent = region.accent
	for _, side in { -1, 1 } do
		local base = at + n * (halfSpan * side)
		Kit.decor(
			parent,
			"GatePillar",
			Vector3.new(2.2, 17 + rise, 2.2),
			CFrame.lookAt(
				base + Vector3.new(0, 8.5 + rise / 2, 0),
				look + Vector3.new(0, 8.5 + rise / 2, 0) + n * (halfSpan * side)
			),
			STEEL,
			Enum.Material.Concrete
		)
		Kit.decor(
			parent,
			"GateFoot",
			Vector3.new(3.4, 1.2, 3.4),
			CFrame.lookAt(base + Vector3.new(0, 0.6, 0), look + n * (halfSpan * side)),
			DARK,
			Enum.Material.Concrete
		)
	end
	local top = at + Vector3.new(0, 16.4 + rise, 0)
	Kit.decor(
		parent,
		"GateBeam",
		Vector3.new(halfSpan * 2 + 3, 2.2, 2.4),
		CFrame.lookAt(top, top + n) * CFrame.Angles(0, math.rad(90), 0),
		DARK,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"GateStrip",
		Vector3.new(halfSpan * 2 + 3.2, 0.4, 2.6),
		CFrame.lookAt(top - Vector3.new(0, 1.3, 0), top - Vector3.new(0, 1.3, 0) + n)
			* CFrame.Angles(0, math.rad(90), 0),
		accent,
		Enum.Material.Neon
	)
	for _, face in { -1, 1 } do
		local sign = Props.sign(
			parent,
			"GateSign",
			string.upper(region.name),
			Vector3.new(math.min(halfSpan * 2 - 2, 26), 2.2, 0.3),
			top + tangent * (1.35 * face),
			tangent * face,
			DARK,
			WHITE
		)
		sign.CanCollide = false
		sign.CanQuery = false
		sign.CanTouch = false
	end
end

function RegionGateways.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "RegionGateways"
	local placed: { [string]: { Vector3 } } = {}
	for _, road in Roads.list do
		if
			(road.kind == "Dirt" and not ENTRY_TRACKS[road.id])
			or road.id == "TollBridge"
			or road.id == "SpeedwayOval"
			or road.id == "BogPier"
		then
			continue
		end
		local line = Roads.polyline(road)
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local length = (b - a).Magnitude
			if length < 1 then
				continue
			end
			local dir = (b - a) / length
			local previous = Regions.at(a.X, a.Z)
			local step = 2
			-- Runs a step past the segment end so a boundary right at a vertex is still seen.
			for d = step, length + step, step do
				local p = a + dir * d
				local region = Regions.at(p.X, p.Z)
				if
					region
					and region ~= previous
					and not region.secret
					and (p.Y <= 5 or road.id == "WidowmakerPass")
				then
					local list: { Vector3 } = placed[region.id] or {}
					placed[region.id] = list
					local near = false
					for _, q in list do
						if (q - p).Magnitude < 150 then
							near = true
						end
					end
					if not near then
						table.insert(list, p)
						gateway(
							folder,
							Vector3.new(p.X, 0, p.Z),
							Vector3.new(dir.X, 0, dir.Z).Unit,
							road.width / 2 + 4,
							region,
							math.max(p.Y, 0)
						)
					end
				end
				previous = region
			end
		end
	end
	folder.Parent = props
end

return RegionGateways
