--!strict
-- RegionBeacons (map lane, LANE_WORKLIST "Update 2.5 / Map", UPDATE25_AND_3_SPECS A6): one Garage Beacon per
-- region, beside the road where it first crosses into the region (the same crossing the region gateway marks).
-- Westfield's beacon is the Starter Garage, and the secret Whiteout Valley gets its own later, so both are skipped.
-- Props only: a stone plinth, a pole and a neon ring in the region's accent colour. The plinth carries the tag
-- "GarageBeacon" and attributes RegionId, BeaconId ("beacon_<region>") and the ViewX/ViewZ approach point on the
-- road side, so the build lane's prompt and the audit both have a clear spot to stand on.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local RegionBeacons = {}

local STONE = Color3.fromRGB(150, 148, 142)
local DARK = Color3.fromRGB(34, 36, 42)

local SKIP: { [string]: boolean } = { Westfield = true }

-- Roads that never count as a front door (same rule as the gateways, minus the Pass exemption).
local function counts(road: Roads.Road): boolean
	return road.id ~= "TollBridge" and road.id ~= "SpeedwayOval" and road.id ~= "BogPier"
end

local function beacon(
	parent: Instance,
	region: Regions.Region,
	at: Vector3,
	toRoad: Vector3
): BasePart
	local plinth = Props.cylinder(
		parent,
		"BeaconPlinth",
		1.2,
		4.4,
		Vector3.new(at.X, 0, at.Z),
		STONE,
		{ collide = true, query = true, material = Enum.Material.Concrete }
	)
	Props.cylinder(
		parent,
		"BeaconPole",
		9,
		0.7,
		Vector3.new(at.X, 1.2, at.Z),
		DARK,
		{ collide = true, query = false, material = Enum.Material.Metal }
	)
	local ring = Props.cylinder(
		parent,
		"BeaconRing",
		0.7,
		4.6,
		Vector3.new(at.X, 9.4, at.Z),
		region.accent,
		{ collide = false, query = false, shadow = false, material = Enum.Material.Neon }
	)
	ring.Name = "BeaconRing"
	local light = Instance.new("PointLight")
	light.Color = region.accent
	light.Range = 22
	light.Brightness = 1.2
	light.Parent = ring
	plinth:SetAttribute("RegionId", region.id)
	plinth:SetAttribute("BeaconId", "beacon_" .. region.id)
	plinth:SetAttribute("ViewX", at.X + toRoad.X * 6)
	plinth:SetAttribute("ViewZ", at.Z + toRoad.Z * 6)
	CollectionService:AddTag(plinth, "GarageBeacon")
	return plinth
end

function RegionBeacons.build(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local folder = Instance.new("Folder")
	folder.Name = "RegionBeacons"
	folder.Parent = props
	local done: { [string]: boolean } = {}
	for _, road in Roads.list do
		if not counts(road) then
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
			for d = 2, length + 2, 2 do
				local p = a + dir * d
				local region = Regions.at(p.X, p.Z)
				if
					region
					and region ~= previous
					and not region.secret
					and not SKIP[region.id]
					and not done[region.id]
					and p.Y <= 5
				then
					local n = Vector3.new(-dir.Z, 0, dir.X).Unit
					local reach = road.width / 2 + 12
					for _, side in { 1, -1 } do
						local at = Vector3.new(p.X, 0, p.Z) + n * (reach * side)
						if
							Regions.at(at.X, at.Z) == region
							and Kit.free("beacon " .. region.id, at, 8)
						then
							beacon(folder, region, at, n * -side)
							done[region.id] = true
							break
						end
					end
				end
				previous = region
			end
		end
	end
	-- A region whose only crossing is up a hillside (the Dustbowl, over Widowmaker Pass) gets its beacon at the first
	-- low road point inside it instead.
	for _, region in Regions.list do
		if done[region.id] or SKIP[region.id] or region.secret then
			continue
		end
		for _, road in Roads.list do
			if done[region.id] or not counts(road) then
				continue
			end
			local line = Roads.polyline(road)
			for i = 1, #line - 1 do
				local a, b = line[i], line[i + 1]
				local length = (b - a).Magnitude
				if done[region.id] or length < 1 then
					continue
				end
				local dir = (b - a) / length
				for d = 0, length, 4 do
					local p = a + dir * d
					if Regions.at(p.X, p.Z) ~= region or p.Y > 5 or done[region.id] then
						continue
					end
					local n = Vector3.new(-dir.Z, 0, dir.X).Unit
					for _, side in { 1, -1 } do
						local at = Vector3.new(p.X, 0, p.Z) + n * ((road.width / 2 + 12) * side)
						if
							Regions.at(at.X, at.Z) == region
							and Kit.free("beacon " .. region.id, at, 8)
						then
							beacon(folder, region, at, n * -side)
							done[region.id] = true
							break
						end
					end
				end
			end
		end
	end
	local missing = {}
	for _, region in Regions.list do
		if not done[region.id] and not SKIP[region.id] and not region.secret then
			table.insert(missing, region.id)
		end
	end
	print(
		"[RegionBeacons] placed "
			.. #CollectionService:GetTagged("GarageBeacon")
			.. ", missing: "
			.. (if #missing > 0 then table.concat(missing, ", ") else "none")
	)
end

return RegionBeacons
