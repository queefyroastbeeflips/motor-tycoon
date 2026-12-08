--!strict
-- CliffRails (map lane art pass): the two mountain roads (Widowmaker Pass and the Old Smokey road) climb well above the
-- ground, and the open edge looked unfinished. This adds a guardrail along both sides wherever the road is more than
-- 6 studs up: steel posts, a corrugated W-beam rail and a red reflector every few posts, with a gap at each end so it
-- never boxes in a junction. Decor only (no collide, no query, no shadow), so a truck that drifts wide is never
-- snagged. Under Map.Props. The shapes are our own; no vendor pack is used.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local CliffRails = {}

local ROADS: { [string]: boolean } = { WidowmakerPass = true, SmokeyRoad = true }
local MIN_HEIGHT = 6
local STEP = 6
local STEEL = Color3.fromRGB(176, 180, 188)
local POST = Color3.fromRGB(90, 94, 102)
local RED = Color3.fromRGB(214, 48, 44)

local function section(parent: Instance, at: Vector3, dir: Vector3, side: Vector3, index: number)
	local base = at + side
	local look = base + dir
	Kit.decor(
		parent,
		"RailPost",
		Vector3.new(0.5, 2.6, 0.5),
		CFrame.lookAt(base + Vector3.new(0, 1.3, 0), look + Vector3.new(0, 1.3, 0)),
		POST,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"RailBeam",
		Vector3.new(0.3, 0.9, STEP + 0.2),
		CFrame.lookAt(
			base + dir * (STEP / 2) + Vector3.new(0, 2, 0),
			look + dir * (STEP / 2) + Vector3.new(0, 2, 0)
		),
		STEEL,
		Enum.Material.Metal
	)
	if index % 3 == 0 then
		Kit.decor(
			parent,
			"RailReflector",
			Vector3.new(0.4, 0.5, 0.15),
			CFrame.lookAt(base + Vector3.new(0, 2.7, 0), look + Vector3.new(0, 2.7, 0)),
			RED,
			Enum.Material.Neon
		)
	end
end

function CliffRails.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "CliffRails"
	for _, road in Roads.list do
		if not ROADS[road.id] then
			continue
		end
		local line = Roads.polyline(road)
		local offset = road.width / 2 + 1.2
		local count = 0
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local length = (b - a).Magnitude
			if length < 0.5 then
				continue
			end
			local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
			local side = Vector3.new(-dir.Z, 0, dir.X) * offset
			local d = 0
			while d < length do
				local p = a:Lerp(b, d / length)
				-- Skip the first and last 30 studs of the road, and anything low.
				local ends = math.min(i, #line - i)
				if p.Y > MIN_HEIGHT and not (ends <= 1 and (d < 30 or length - d < 30)) then
					count += 1
					section(folder, Vector3.new(p.X, p.Y, p.Z), dir, side, count)
					section(folder, Vector3.new(p.X, p.Y, p.Z), dir, -side, count)
				end
				d += STEP
			end
		end
	end
	folder.Parent = props
end

return CliffRails
