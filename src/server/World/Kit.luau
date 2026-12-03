--!strict
-- Kit (map lane, Session E): the small building helpers the frontier areas share (Crusher Quarry, Slag Gorge, Old
-- Smokey, Dustbowl, Bogwater, Whiteout Valley). Solid things go in an Atomic Model under Map.Buildings; thin decor
-- goes under Map.Props. Nothing here makes a light: lamps still go through Props.lamp (capped).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = require(script.Parent.Props)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local Kit = {}

export type Place = Vector3 | CFrame

local function toCFrame(at: Place): CFrame
	if typeof(at) == "CFrame" then
		return at
	end
	return CFrame.new(at :: Vector3)
end

-- A part that collides and can be raycast (audited against roads when it sits under Map.Buildings).
function Kit.solid(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Place,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		parent,
		name,
		size,
		toCFrame(at),
		color,
		{ collide = true, query = true, material = material }
	)
end

-- A part that collides but is invisible to raycasts and the road audit (terraces, rock, pillars).
function Kit.mass(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Place,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		parent,
		name,
		size,
		toCFrame(at),
		color,
		{ collide = true, query = false, shadow = false, material = material }
	)
end

-- Pure decoration: no collision, no query, no shadow.
function Kit.decor(
	parent: Instance,
	name: string,
	size: Vector3,
	at: Place,
	color: Color3,
	material: Enum.Material?
): Part
	return Props.part(
		parent,
		name,
		size,
		toCFrame(at),
		color,
		{ collide = false, query = false, shadow = false, material = material }
	)
end

-- A new Atomic building Model under Map.Buildings with a Place attribute and a tag.
function Kit.building(map: Instance, name: string, place: string, tag: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	model:SetAttribute("Place", place)
	CollectionService:AddTag(model, tag)
	model.Parent = map:FindFirstChild("Buildings")
	return model
end

-- A folder under Map.Props for one area's decor.
function Kit.folder(map: Instance, name: string): Folder
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = map:FindFirstChild("Props")
	return folder
end

-- true when a site is clear of every road by `margin` studs; otherwise warns and returns false.
function Kit.free(label: string, at: Vector3, margin: number): boolean
	if Roads.inCorridor(Vector3.new(at.X, 0, at.Z), margin) then
		warn("[Kit] skipped " .. label .. ": a road is in the way")
		return false
	end
	return true
end

-- Smoke or steam rising from the top of a part.
function Kit.smoke(part: BasePart, rate: number, size: number?, color: Color3?)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(0, part.Size.Y / 2, 0)
	attachment.Parent = part
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(5, 9)
	emitter.Speed = NumberRange.new(5, 9)
	emitter.SpreadAngle = Vector2.new(10, 10)
	emitter.Acceleration = Vector3.new(4, 1, 0)
	emitter.Color = ColorSequence.new(color or Color3.fromRGB(120, 120, 124))
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	local big = size or 3
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, big),
		NumberSequenceKeypoint.new(1, big * 4),
	})
	emitter.LightEmission = 0
	emitter.Parent = attachment
end

-- A steady snowfall from a flat transparent part.
function Kit.snow(part: BasePart, rate: number)
	local attachment = Instance.new("Attachment")
	attachment.Parent = part
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(8, 12)
	emitter.Speed = NumberRange.new(5, 8)
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.Acceleration = Vector3.new(2, 0, 0)
	emitter.Size = NumberSequence.new(0.5)
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
	emitter.Transparency = NumberSequence.new(0.15)
	emitter.Parent = attachment
end

-- A pillar from the ground up to a road's underside (decor, so it never snags a truck).
function Kit.pillar(parent: Instance, x: number, z: number, topY: number, diameter: number?)
	if topY < 3 then
		return
	end
	local d = diameter or 3
	Props.cylinder(
		parent,
		"Pillar",
		topY - 0.6,
		d,
		Vector3.new(x, 0, z),
		Color3.fromRGB(110, 106, 100),
		{
			collide = false,
			query = false,
			shadow = false,
			material = Enum.Material.Concrete,
		}
	)
end

-- Pillars under every road segment of `roadId` that is higher than 3 studs, about `spacing` studs apart.
function Kit.pillarsUnder(parent: Instance, roadId: string, spacing: number, diameter: number?)
	local travelled = spacing
	for _, seg in Roads.segments() do
		if seg.roadId == roadId then
			local length = (seg.b - seg.a).Magnitude
			travelled += length
			if travelled >= spacing then
				travelled = 0
				local mid = (seg.a + seg.b) / 2
				Kit.pillar(parent, mid.X, mid.Z, mid.Y - Roads.THICKNESS, diameter)
			end
		end
	end
end

-- Scatters `count` things with a seeded Random inside a rectangle, skipping anything in a road corridor or in any
-- of the `avoid` rectangles ({ minX, maxX, minZ, maxZ }). `place(position, random)` builds one.
function Kit.scatter(
	count: number,
	seed: number,
	minX: number,
	maxX: number,
	minZ: number,
	maxZ: number,
	margin: number,
	avoid: { { number } }?,
	place: (Vector3, Random) -> ()
)
	local random = Random.new(seed)
	local made, tries = 0, 0
	while made < count and tries < count * 12 do
		tries += 1
		local x = random:NextNumber(minX, maxX)
		local z = random:NextNumber(minZ, maxZ)
		local point = Vector3.new(x, 0, z)
		local blocked = Roads.inCorridor(point, margin)
		if not blocked and avoid then
			for _, r in avoid do
				if x >= r[1] and x <= r[2] and z >= r[3] and z <= r[4] then
					blocked = true
					break
				end
			end
		end
		if not blocked then
			made += 1
			place(point, random)
		end
	end
end

return Kit
