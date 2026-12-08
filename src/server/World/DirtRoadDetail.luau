--!strict
-- DirtRoadDetail (map lane art pass): dirt roads look used. Two darker wheel ruts and a pale crown down the
-- middle of every dirt track, tufts and stones along the verges, and on the farm and logging tracks sections of
-- split-rail fence with hay bales, a mailbox and a field gate now and then. Decor only (no collision, no query).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local DirtRoadDetail = {}

local NO_RUTS: { [string]: boolean } = {
	StuntRoad = true,
	HiddenPath = true,
	BogPier = true,
	ColdRoad = true,
	FrostRoad = true,
	WidowmakerPass = true,
}
local FENCED: { [string]: boolean } = {
	GateCutoff = true,
	LoggersTrail = true,
	BarnTrailEast = true,
	BarnTrailWest = true,
	LakeRoad = true,
	DustMain = true,
}
local FARM: { [string]: boolean } = { BarnTrailEast = true, BarnTrailWest = true }

local RAIL = Color3.fromRGB(112, 82, 56)
local HAY = Color3.fromRGB(206, 178, 92)
local MAX_FENCE_POSTS = 420

local function hits(start: number, length: number, offset: number, spacing: number): { number }
	local out = {}
	local k = math.max(0, math.ceil((start - offset) / spacing))
	while offset + k * spacing < start + length do
		table.insert(out, offset + k * spacing - start)
		k += 1
	end
	return out
end

local function dirtColor(road: Roads.Road): Color3
	local base = road.color or Color3.fromRGB(120, 96, 66)
	return Color3.new(base.R * 0.72, base.G * 0.72, base.B * 0.72)
end

local function ruts(folder: Instance, road: Roads.Road, a: Vector3, b: Vector3, left: Vector3)
	local mid = (a + b) / 2
	local length = (b - a).Magnitude
	local dark = dirtColor(road)
	for _, side in { -1, 1 } do
		local at = mid
			+ left * side * (road.width * 0.18)
			+ Vector3.new(0, Roads.ROAD_TOP + 0.02, 0)
		Kit.decor(
			folder,
			"Rut",
			Vector3.new(1.3, 0.04, length),
			CFrame.lookAt(at, at + (b - a)),
			dark,
			Enum.Material.Ground
		)
	end
end

local function fenceRun(folder: Instance, from: Vector3, to: Vector3)
	local d = to - from
	local length = d.Magnitude
	for _, y in { 1.1, 2.3 } do
		local at = (from + to) / 2 + Vector3.new(0, y, 0)
		Kit.decor(
			folder,
			"Rail",
			Vector3.new(0.25, 0.3, length),
			CFrame.lookAt(at, at + d),
			RAIL,
			Enum.Material.Wood
		)
	end
end

local function hayBale(folder: Instance, base: Vector3, along: Vector3)
	local p = Props.cylinder(
		folder,
		"HayBale",
		3,
		3.4,
		base,
		HAY,
		{ material = Enum.Material.Fabric, collide = false, query = false, shadow = false }
	)
	p.CFrame = CFrame.lookAt(base + Vector3.new(0, 1.7, 0), base + Vector3.new(0, 1.7, 0) + along)
		* CFrame.Angles(0, math.rad(90), 0)
end

local function mailbox(folder: Instance, base: Vector3)
	Kit.decor(
		folder,
		"MailPost",
		Vector3.new(0.4, 3, 0.4),
		base + Vector3.new(0, 1.5, 0),
		RAIL,
		Enum.Material.Wood
	)
	Kit.decor(
		folder,
		"Mailbox",
		Vector3.new(1.4, 1, 0.9),
		base + Vector3.new(0, 3.2, 0),
		Color3.fromRGB(70, 70, 76),
		Enum.Material.Metal
	)
	Kit.decor(
		folder,
		"MailFlag",
		Vector3.new(0.15, 0.7, 0.15),
		base + Vector3.new(0.8, 3.4, 0),
		Color3.fromRGB(200, 50, 50),
		Enum.Material.Plastic
	)
end

function DirtRoadDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "DirtRoadDetail"
	local rng = Random.new(8821)
	for _, road in Roads.list do
		if road.kind ~= "Dirt" then
			continue
		end
		local line = Roads.polyline(road)
		local half = road.width / 2
		local start = 0
		local lastPost: Vector3? = nil
		local posts = 0
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local dir = b - a
			local length = dir.Magnitude
			if length < 1 then
				continue
			end
			local along = dir / length
			local left = Vector3.new(-along.Z, 0, along.X)
			if not NO_RUTS[road.id] then
				ruts(folder, road, a, b, left)
			end
			-- Verge tufts and stones.
			for _, d in hits(start, length, 7, 17) do
				local side = if rng:NextNumber() < 0.5 then -1 else 1
				local base = a + along * d + left * side * (half + rng:NextNumber(0.8, 3))
				if not Roads.inCorridor(base, 0.4) then
					if rng:NextNumber() < 0.55 then
						Kit.decor(
							folder,
							"Tuft",
							Vector3.new(1.2, rng:NextNumber(0.8, 1.6), 1.2),
							base + Vector3.new(0, 0.5, 0),
							Color3.fromRGB(96, 124, 60),
							Enum.Material.Grass
						)
					else
						Kit.decor(
							folder,
							"Stone",
							Vector3.new(rng:NextNumber(0.8, 1.6), 0.7, rng:NextNumber(0.8, 1.4)),
							CFrame.new(base + Vector3.new(0, 0.3, 0))
								* CFrame.Angles(0, rng:NextNumber(0, 3), 0),
							Color3.fromRGB(128, 124, 114),
							Enum.Material.Slate
						)
					end
				end
			end
			if FENCED[road.id] then
				for _, d in hits(start, length, 0, 6) do
					local travelled = start + d
					if travelled % 170 < 100 and posts < MAX_FENCE_POSTS then
						local base = a + along * d + left * (half + 2.4)
						if Roads.inCorridor(base, 0.5) then
							lastPost = nil
						else
							Kit.decor(
								folder,
								"FencePost",
								Vector3.new(0.5, 3.2, 0.5),
								base + Vector3.new(0, 1.6, 0),
								RAIL,
								Enum.Material.Wood
							)
							posts += 1
							if lastPost and (lastPost - base).Magnitude < 8 then
								fenceRun(folder, lastPost, base)
							end
							lastPost = base
						end
					else
						lastPost = nil
					end
				end
			end
			if FARM[road.id] then
				for _, d in hits(start, length, 90, 230) do
					local base = a + along * d - left * (half + 4)
					if not Roads.inCorridor(base, 1.5) then
						hayBale(folder, base, along)
						hayBale(folder, base + along * 3.6, along)
						hayBale(folder, base + along * 1.8 + Vector3.new(0, 3, 0), along)
					end
				end
				for _, d in hits(start, length, 160, 460) do
					local base = a + along * d + left * (half + 3.6)
					if not Roads.inCorridor(base, 1) then
						mailbox(folder, base)
					end
				end
			end
			start += length
		end
	end
	folder.Parent = props
end

return DirtRoadDetail
