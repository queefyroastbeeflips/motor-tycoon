--!strict
-- LandmarkDetail (map lane art pass): a ring of themed clutter around each named landmark so it reads as a place,
-- not a lone model on a flat field. Each landmark has a theme (what is lying around) and a seed, so the result is
-- the same every server start. Decor only (no collision, no query, no shadow) under Map.Props, about 28 parts per
-- landmark. The Old Rail Crossing is skipped: it sits on Main Street and the road audit owns that space.
-- Props sit 15 to 28 studs from the landmark centre, outside every landmark model.

local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local LandmarkConfig = require(game:GetService("ReplicatedStorage").Shared.Config.Landmarks)

local LandmarkDetail = {}

type Kind = string

local THEMES: { [string]: { kinds: { Kind }, tint: Color3 } } = {
	WaterTower = {
		kinds = { "rock", "weed", "barrel", "plank", "weed" },
		tint = Color3.fromRGB(124, 96, 70),
	},
	DriveInSign = {
		kinds = { "tire", "crate", "weed", "can", "weed" },
		tint = Color3.fromRGB(176, 60, 70),
	},
	RadioMast = {
		kinds = { "cable", "rock", "crate", "weed", "rock" },
		tint = Color3.fromRGB(150, 150, 154),
	},
	GrainSilo = {
		kinds = { "bale", "bale", "weed", "crate", "rock" },
		tint = Color3.fromRGB(200, 170, 90),
	},
	CollapsedBridge = {
		kinds = { "rubble", "rubble", "rock", "weed", "plank" },
		tint = Color3.fromRGB(130, 124, 116),
	},
	GasStation = {
		kinds = { "tire", "barrel", "can", "rubble", "weed" },
		tint = Color3.fromRGB(150, 82, 52),
	},
	WindTurbine = {
		kinds = { "rock", "weed", "cable", "weed", "rock" },
		tint = Color3.fromRGB(190, 190, 186),
	},
	GravelPit = {
		kinds = { "rock", "rock", "rubble", "barrel", "tire" },
		tint = Color3.fromRGB(120, 112, 100),
	},
}

local WEED = Color3.fromRGB(96, 124, 62)
local WEED_DRY = Color3.fromRGB(156, 142, 84)
local STONE = Color3.fromRGB(112, 108, 100)
local WOOD = Color3.fromRGB(140, 104, 70)
local RUST = Color3.fromRGB(150, 82, 52)
local BLACK = Color3.fromRGB(30, 30, 32)

local function place(parent: Instance, kind: Kind, x: number, z: number, rng: Random)
	local yaw = rng:NextNumber(0, math.pi * 2)
	if kind == "rock" then
		local s = rng:NextNumber(1.6, 4)
		Kit.decor(
			parent,
			"Rock",
			Vector3.new(s * 1.3, s * 0.8, s),
			CFrame.new(x, s * 0.3, z) * CFrame.Angles(0, yaw, math.rad(rng:NextNumber(-8, 8))),
			STONE,
			Enum.Material.Slate
		)
	elseif kind == "weed" then
		for k = 1, 3 do
			local h = rng:NextNumber(1.4, 3.2)
			Kit.decor(
				parent,
				"Weed",
				Vector3.new(0.4, h, 0.4),
				CFrame.new(x + k * 0.6, h / 2, z + rng:NextNumber(-0.5, 0.5))
					* CFrame.Angles(0, 0, math.rad(rng:NextNumber(-14, 14))),
				if k == 2 then WEED_DRY else WEED
			)
		end
	elseif kind == "crate" then
		local s = rng:NextNumber(1.8, 2.8)
		Kit.decor(
			parent,
			"Crate",
			Vector3.new(s, s, s),
			CFrame.new(x, s / 2, z) * CFrame.Angles(0, yaw, 0),
			WOOD,
			Enum.Material.Wood
		)
	elseif kind == "barrel" then
		local barrel = Props.cylinder(
			parent,
			"Barrel",
			2.6,
			1.9,
			Vector3.new(x, 0, z),
			if rng:NextNumber() > 0.5 then RUST else Color3.fromRGB(60, 90, 140),
			{ material = Enum.Material.Metal }
		)
		barrel.CanCollide = false
	elseif kind == "tire" then
		Props.cylinder(parent, "Tire", 0.9, 2.8, Vector3.new(x, 0, z), BLACK)
		Props.cylinder(parent, "Tire", 0.9, 2.8, Vector3.new(x, 0.9, z), BLACK)
	elseif kind == "plank" then
		Kit.decor(
			parent,
			"Plank",
			Vector3.new(rng:NextNumber(4, 7), 0.3, 1),
			CFrame.new(x, 0.3, z) * CFrame.Angles(0, yaw, math.rad(rng:NextNumber(-6, 6))),
			WOOD,
			Enum.Material.WoodPlanks
		)
	elseif kind == "bale" then
		local bale = Props.cylinder(
			parent,
			"HayBale",
			2.2,
			3,
			Vector3.new(x, 0, z),
			Color3.fromRGB(206, 176, 94),
			{ material = Enum.Material.Fabric }
		)
		bale.CanCollide = false
	elseif kind == "rubble" then
		for _ = 1, 3 do
			local s = rng:NextNumber(1, 2.6)
			Kit.decor(
				parent,
				"Rubble",
				Vector3.new(s, s * 0.7, s * 1.2),
				CFrame.new(x + rng:NextNumber(-1.5, 1.5), s * 0.3, z + rng:NextNumber(-1.5, 1.5))
					* CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), yaw, 0),
				STONE,
				Enum.Material.Concrete
			)
		end
	elseif kind == "cable" then
		local spool = Props.cylinder(
			parent,
			"CableSpool",
			1.2,
			3.2,
			Vector3.new(x, 0, z),
			WOOD,
			{ material = Enum.Material.Wood }
		)
		spool.CanCollide = false
		Kit.decor(parent, "CableWrap", Vector3.new(2, 2.2, 2.2), Vector3.new(x, 1.6, z), BLACK).Shape =
			Enum.PartType.Cylinder
	else -- can: a dented little canister
		local can = Props.cylinder(
			parent,
			"Can",
			1,
			0.8,
			Vector3.new(x, 0, z),
			RUST,
			{ material = Enum.Material.CorrodedMetal }
		)
		can.CanCollide = false
	end
end

function LandmarkDetail.build(props: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "LandmarkDetail"
	for _, landmark in LandmarkConfig.list do
		local theme = THEMES[landmark.id]
		if theme then
			local rng = Random.new(#landmark.id * 977 + math.floor(landmark.position.X) % 1000)
			local c = landmark.position
			for i = 1, 28 do
				local angle = (i / 28) * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
				local r = rng:NextNumber(15, 28)
				local kind = theme.kinds[(i - 1) % #theme.kinds + 1] :: Kind
				place(folder, kind, c.X + math.cos(angle) * r, c.Z + math.sin(angle) * r, rng)
			end
		end
	end
	folder.Parent = props
end

return LandmarkDetail
