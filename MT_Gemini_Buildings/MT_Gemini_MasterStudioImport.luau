--!strict
-- Motor Tycoon — Unified Roblox Studio Master Importer (Batches 1-7, All 23 Models)
-- Usage:
--   1. Place MT_Gemini_MasterCatalog.luau as a ModuleScript in ServerStorage.
--   2. Fill in the rbxassetid:// strings for any uploaded MeshParts (blank IDs spawn exact-size graybox fallback Parts).
--   3. Run this script in Roblox Studio's Command Bar to assemble all 23 Tools, Buildings, and Machines into ServerStorage.MT_Gemini_Assets.

local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")

local Catalog = require(ServerStorage:WaitForChild("MT_Gemini_MasterCatalog"))

local MATERIAL_LOOK: { [string]: { color: Color3, material: Enum.Material } } = {
	AgedConcrete       = { color = Color3.fromRGB(138, 135, 128), material = Enum.Material.Concrete },
	AmberAccent        = { color = Color3.fromRGB(240, 130,  20), material = Enum.Material.SmoothPlastic },
	BareMetal          = { color = Color3.fromRGB(163, 171, 181), material = Enum.Material.Metal },
	BarkBrown          = { color = Color3.fromRGB( 77,  54,  36), material = Enum.Material.Wood },
	BrassAccent        = { color = Color3.fromRGB(209, 168,  56), material = Enum.Material.Metal },
	BrassMetal         = { color = Color3.fromRGB(212, 175,  55), material = Enum.Material.Metal },
	BrickRed           = { color = Color3.fromRGB(148,  79,  59), material = Enum.Material.Brick },
	CanvasTarp         = { color = Color3.fromRGB(163, 148, 107), material = Enum.Material.Fabric },
	CartRed            = { color = Color3.fromRGB(173,  46,  41), material = Enum.Material.SmoothPlastic },
	ConcreteFloor      = { color = Color3.fromRGB(140, 143, 138), material = Enum.Material.Concrete },
	ConcreteWall       = { color = Color3.fromRGB(163, 163, 156), material = Enum.Material.Concrete },
	CorrugatedBlue     = { color = Color3.fromRGB( 61,  87, 107), material = Enum.Material.Metal },
	CreamPlate         = { color = Color3.fromRGB(224, 214, 184), material = Enum.Material.SmoothPlastic },
	DarkRubber         = { color = Color3.fromRGB( 23,  23,  26), material = Enum.Material.SmoothPlastic },
	DarkSteel          = { color = Color3.fromRGB( 38,  43,  51), material = Enum.Material.Metal },
	DarkTrim           = { color = Color3.fromRGB( 36,  38,  46), material = Enum.Material.Metal },
	DetectorGreen      = { color = Color3.fromRGB( 61, 199,  92), material = Enum.Material.Neon },
	FreshPine          = { color = Color3.fromRGB(173, 133,  84), material = Enum.Material.Wood },
	FuelCream          = { color = Color3.fromRGB(224, 217, 199), material = Enum.Material.SmoothPlastic },
	FuelRed            = { color = Color3.fromRGB(194,  51,  46), material = Enum.Material.SmoothPlastic },
	HazardYellow       = { color = Color3.fromRGB(235, 189,  41), material = Enum.Material.SmoothPlastic },
	IndustrialGray     = { color = Color3.fromRGB( 92,  99, 110), material = Enum.Material.Metal },
	IronSteel          = { color = Color3.fromRGB( 99, 110, 122), material = Enum.Material.Metal },
	LampGlow           = { color = Color3.fromRGB(250, 235, 184), material = Enum.Material.Neon },
	LanternGlow        = { color = Color3.fromRGB(245, 194,  61), material = Enum.Material.Neon },
	LightStone         = { color = Color3.fromRGB(209, 201, 184), material = Enum.Material.Concrete },
	LightWood          = { color = Color3.fromRGB(173, 133,  87), material = Enum.Material.Wood },
	MachineBlue        = { color = Color3.fromRGB( 51,  92, 138), material = Enum.Material.Metal },
	MachineGreen       = { color = Color3.fromRGB( 61, 112,  87), material = Enum.Material.Metal },
	MachineRed         = { color = Color3.fromRGB(168,  51,  46), material = Enum.Material.Metal },
	MossGreen          = { color = Color3.fromRGB( 69, 102,  61), material = Enum.Material.Grass },
	MotorsBlue         = { color = Color3.fromRGB( 82, 107, 158), material = Enum.Material.SmoothPlastic },
	PaintedSteel_Olive = { color = Color3.fromRGB( 94, 104,  60), material = Enum.Material.SmoothPlastic },
	PaintedSteel_Teal  = { color = Color3.fromRGB( 46, 112,  92), material = Enum.Material.SmoothPlastic },
	PaintedSteel_Torch = { color = Color3.fromRGB(140,  40,  30), material = Enum.Material.SmoothPlastic },
	PlasmaBlue         = { color = Color3.fromRGB( 41, 107, 184), material = Enum.Material.SmoothPlastic },
	PlasmaGlow         = { color = Color3.fromRGB( 51, 224, 250), material = Enum.Material.Neon },
	RoofMetal          = { color = Color3.fromRGB( 61,  69,  82), material = Enum.Material.Metal },
	RustAccent         = { color = Color3.fromRGB(138,  71,  43), material = Enum.Material.CorrodedMetal },
	RustMetal          = { color = Color3.fromRGB(138,  74,  46), material = Enum.Material.CorrodedMetal },
	RustTin            = { color = Color3.fromRGB(133,  69,  41), material = Enum.Material.CorrodedMetal },
	SafetyOrange       = { color = Color3.fromRGB(224, 107,  31), material = Enum.Material.SmoothPlastic },
	SawmillTimber      = { color = Color3.fromRGB(117,  79,  48), material = Enum.Material.Wood },
	ScrapGreen         = { color = Color3.fromRGB( 79, 120,  87), material = Enum.Material.SmoothPlastic },
	ShowroomTile       = { color = Color3.fromRGB(214, 217, 219), material = Enum.Material.SmoothPlastic },
	SignBoard          = { color = Color3.fromRGB( 41,  46,  56), material = Enum.Material.SmoothPlastic },
	StatusGlow         = { color = Color3.fromRGB( 56, 224, 112), material = Enum.Material.Neon },
	StoneGray          = { color = Color3.fromRGB(112, 115, 117), material = Enum.Material.Slate },
	TrailerTan         = { color = Color3.fromRGB(176, 150,  97), material = Enum.Material.WoodPlanks },
	WarmWood           = { color = Color3.fromRGB(133,  89,  54), material = Enum.Material.Wood },
	WeatheredWood      = { color = Color3.fromRGB( 97,  87,  71), material = Enum.Material.WoodPlanks },
	WindowGlass        = { color = Color3.fromRGB(133, 184, 209), material = Enum.Material.Glass },
	WorkWood           = { color = Color3.fromRGB(158, 117,  71), material = Enum.Material.Wood },
}

local rootFolder = ServerStorage:FindFirstChild("MT_Gemini_Assets") or Instance.new("Folder")
rootFolder.Name = "MT_Gemini_Assets"
rootFolder.Parent = ServerStorage

local function vec(t: { number }): Vector3
	return Vector3.new(t[1], t[2], t[3])
end

for assetName, spec in pairs(Catalog.ASSETS) do
	local catFolder = rootFolder:FindFirstChild(spec.category) or Instance.new("Folder")
	catFolder.Name = spec.category
	catFolder.Parent = rootFolder

	local container: Instance = if spec.isTool then Instance.new("Tool") else Instance.new("Model")
	container.Name = "MT_Gemini_" .. assetName

	local root = Instance.new("Part")
	root.Name = if spec.isTool then "Handle" else "Root"
	root.Size = Vector3.new(0.2, 0.2, 0.2)
	root.CFrame = CFrame.new(0, 5, 0)
	root.Transparency = 1
	root.CanCollide = false
	root.Anchored = not spec.isTool
	root.Parent = container
	if container:IsA("Model") then
		container.PrimaryPart = root
	end

	-- Collision proxy (uses PreciseConvexDecomposition for hollow enterable buildings & chambers)
	local colPart: BasePart
	if spec.collision.id ~= "" then
		colPart = InsertService:CreateMeshPartAsync(spec.collision.id, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Performance)
	else
		colPart = Instance.new("Part")
	end
	colPart.Name = "Collision"
	colPart.Size = vec(spec.collision.size)
	colPart.CFrame = root.CFrame * CFrame.new(vec(spec.collision.center))
	colPart.Transparency = 1
	colPart.CanCollide = not spec.isTool
	colPart.Anchored = not spec.isTool
	colPart.Massless = spec.isTool
	colPart.Parent = container
	local colWeld = Instance.new("WeldConstraint")
	colWeld.Part0 = root; colWeld.Part1 = colPart; colWeld.Parent = colPart

	for partName, pspec in pairs(spec.parts) do
		local look = MATERIAL_LOOK[partName] or { color = Color3.fromRGB(160, 160, 160), material = Enum.Material.SmoothPlastic }
		local mp: BasePart
		if pspec.id ~= "" then
			mp = InsertService:CreateMeshPartAsync(pspec.id, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
		else
			mp = Instance.new("Part")
		end
		mp.Name = partName
		mp.Size = vec(pspec.size)
		mp.CFrame = root.CFrame * CFrame.new(vec(pspec.center))
		mp.Color = look.color
		mp.Material = look.material
		if partName == "WindowGlass" then
			mp.Transparency = 0.45
		end
		mp.CanCollide = false
		mp.Anchored = not spec.isTool
		mp.Massless = spec.isTool
		mp.Parent = container
		local w = Instance.new("WeldConstraint")
		w.Part0 = root; w.Part1 = mp; w.Parent = mp
	end

	container.Parent = catFolder
end

print("Motor Tycoon Master Import complete — all 23 MT_Gemini assets assembled in ServerStorage.MT_Gemini_Assets!")
