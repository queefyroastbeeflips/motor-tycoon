--!strict
-- RoadsideDetail (map lane art pass): the long highways read as roads people drive, not stripes on grass.
-- Along every highway outside town: telephone poles with crossarms and sagging wire on the left side, white
-- reflector posts on the right, a green mile marker every few hundred studs, and an occasional guard-post pair at
-- bends. Decor only (no collision, no query, no shadow). Nothing is built on dirt roads, bridges or the oval.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = require(script.Parent.Kit)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local RoadsideDetail = {}

local SKIP: { [string]: boolean } = {
	TownSpine = true,
	HubStreet = true,
	SquareRoad = true,
	SpeedwayOval = true,
	TollBridge = true,
	StuntRoad = true,
	BogPier = true,
	HiddenPath = true,
}

local POLE_SPACING = 110
local POST_SPACING = 48
local MILE_SPACING = 420
local POLE_COLOR = Color3.fromRGB(96, 70, 48)
local WIRE_COLOR = Color3.fromRGB(30, 30, 34)
local POST_WHITE = Color3.fromRGB(235, 235, 228)
local POST_ORANGE = Color3.fromRGB(230, 120, 40)

-- Keeps clear of the town core, where lamps and sidewalks already do this job.
local function inTown(x: number, z: number): boolean
	return x > -110 and x < 150 and z > -90 and z < 70
end

local function pole(parent: Instance, base: Vector3, along: Vector3)
	local top = base + Vector3.new(0, 20, 0)
	Kit.decor(
		parent,
		"Pole",
		Vector3.new(0.7, 20, 0.7),
		base + Vector3.new(0, 10, 0),
		POLE_COLOR,
		Enum.Material.Wood
	)
	local across = Vector3.new(along.Z, 0, -along.X)
	local arm = Kit.decor(
		parent,
		"Crossarm",
		Vector3.new(6, 0.5, 0.5),
		CFrame.lookAt(top - Vector3.new(0, 1.2, 0), top - Vector3.new(0, 1.2, 0) + across)
			* CFrame.Angles(0, math.rad(90), 0),
		POLE_COLOR,
		Enum.Material.Wood
	)
	arm.Name = "Crossarm"
	for _, s in { -2.4, 0, 2.4 } do
		Kit.decor(
			parent,
			"Insulator",
			Vector3.new(0.3, 0.6, 0.3),
			top - Vector3.new(0, 0.7, 0) + across * s,
			Color3.fromRGB(110, 150, 140),
			Enum.Material.Glass
		)
	end
end

local function wire(parent: Instance, a: Vector3, b: Vector3, offset: number, across: Vector3)
	local pa = a + Vector3.new(0, 19.3, 0) + across * offset
	local pb = b + Vector3.new(0, 19.3, 0) + across * offset
	local mid = (pa + pb) / 2 - Vector3.new(0, 1.4, 0)
	local length = (pb - pa).Magnitude
	local halfA = (mid - pa).Magnitude
	-- Two straight halves meeting at a lowered midpoint make a sag without a curve.
	Kit.decor(
		parent,
		"Wire",
		Vector3.new(0.12, 0.12, halfA),
		CFrame.lookAt((pa + mid) / 2, mid),
		WIRE_COLOR,
		Enum.Material.Metal
	)
	Kit.decor(
		parent,
		"Wire",
		Vector3.new(0.12, 0.12, length - halfA + 0.01),
		CFrame.lookAt((mid + pb) / 2, pb),
		WIRE_COLOR,
		Enum.Material.Metal
	)
end

local function mileMarker(parent: Instance, base: Vector3, along: Vector3, number: number)
	Kit.decor(
		parent,
		"MilePost",
		Vector3.new(0.4, 3, 0.4),
		base + Vector3.new(0, 1.5, 0),
		POST_WHITE,
		Enum.Material.Wood
	)
	local face = Kit.decor(
		parent,
		"MileFace",
		Vector3.new(1.6, 1.1, 0.15),
		CFrame.lookAt(base + Vector3.new(0, 3.2, 0), base + Vector3.new(0, 3.2, 0) + along),
		Color3.fromRGB(40, 110, 70),
		Enum.Material.SmoothPlastic
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = tostring(number)
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	gui.Parent = face
end

-- Distances along a segment [start, start + length) at which a series (offset + k * spacing) fires.
local function hits(start: number, length: number, offset: number, spacing: number): { number }
	local out = {}
	local k = math.max(0, math.ceil((start - offset) / spacing))
	while offset + k * spacing < start + length do
		table.insert(out, offset + k * spacing - start)
		k += 1
	end
	return out
end

function RoadsideDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "RoadsideDetail"
	local poles, posts, miles = 0, 0, 0
	for _, road in Roads.list do
		if road.kind ~= "Highway" or SKIP[road.id] then
			continue
		end
		local line = Roads.polyline(road)
		local half = road.width / 2
		local start = 0
		local lastPole: Vector3? = nil
		local lastAcross = Vector3.new(1, 0, 0)
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			local dir = b - a
			local length = dir.Magnitude
			if length < 1 then
				continue
			end
			local along = dir / length
			local left = Vector3.new(-along.Z, 0, along.X)
			for _, d in hits(start, length, POLE_SPACING / 2, POLE_SPACING) do
				local here = a + along * d
				local base = here + left * (half + 5)
				if inTown(here.X, here.Z) or Roads.inCorridor(base, 1) then
					lastPole = nil
				else
					pole(folder, base, along)
					poles += 1
					if lastPole and (lastPole - base).Magnitude < POLE_SPACING * 1.6 then
						for _, off in { -2.4, 0, 2.4 } do
							wire(folder, lastPole, base, off, lastAcross)
						end
					end
					lastPole = base
					lastAcross = Vector3.new(along.Z, 0, -along.X)
				end
			end
			for _, d in hits(start, length, POST_SPACING / 2, POST_SPACING) do
				local here = a + along * d
				local base = here - left * (half + 1.6)
				if not inTown(here.X, here.Z) and not Roads.inCorridor(base, 0.5) then
					Kit.decor(
						folder,
						"Post",
						Vector3.new(0.3, 3.4, 0.3),
						base + Vector3.new(0, 1.7, 0),
						POST_WHITE,
						Enum.Material.Plastic
					)
					Kit.decor(
						folder,
						"PostTip",
						Vector3.new(0.32, 0.7, 0.32),
						base + Vector3.new(0, 3.1, 0),
						POST_ORANGE,
						Enum.Material.Plastic
					)
					posts += 1
				end
			end
			for _, d in hits(start, length, MILE_SPACING, MILE_SPACING) do
				local here = a + along * d
				local base = here - left * (half + 4)
				if not inTown(here.X, here.Z) and not Roads.inCorridor(base, 1) then
					miles += 1
					mileMarker(folder, base, left, miles)
				end
			end
			start += length
		end
	end
	folder.Parent = props
	return poles, posts, miles
end

return RoadsideDetail
