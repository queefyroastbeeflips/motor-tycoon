--!strict
-- Roblox Studio Command Bar / Plugin Helper for Motor Tycoon Batch 1 Props
-- Assembles MT_Gemini_CuttingTorch (Tool + Handle + NozzleAnchor), MT_Gemini_ScrapSortingBin, and MT_Gemini_MillersSupplyCrate
-- into Workspace.MT_Gemini_Props_Preview using the per-material sub-meshes and bounding-box offsets.
--
-- Usage:
--   1. Import MT_Gemini_Props/parts_by_material/*.obj into Roblox Studio Asset Manager (scale: 1 unit = 1 stud).
--   2. Paste the resulting rbxassetid:// strings into IDS below.
--   3. Paste this script into Studio's Command Bar and press Enter.

local InsertService = game:GetService("InsertService")
local Workspace = game:GetService("Workspace")

local IDS = {
	CuttingTorch = {
		AmberAccent        = "", -- MT_Gemini_CuttingTorch_AmberAccent.obj
		BareMetal          = "", -- MT_Gemini_CuttingTorch_BareMetal.obj
		BrassMetal         = "", -- MT_Gemini_CuttingTorch_BrassMetal.obj
		DarkRubber         = "", -- MT_Gemini_CuttingTorch_DarkRubber.obj
		PaintedSteel_Torch = "", -- MT_Gemini_CuttingTorch_PaintedSteel_Torch.obj
	},
	ScrapSortingBin = {
		AmberAccent       = "", -- MT_Gemini_ScrapSortingBin_AmberAccent.obj
		BareMetal         = "", -- MT_Gemini_ScrapSortingBin_BareMetal.obj
		DarkSteel         = "", -- MT_Gemini_ScrapSortingBin_DarkSteel.obj
		PaintedSteel_Teal = "", -- MT_Gemini_ScrapSortingBin_PaintedSteel_Teal.obj
	},
	MillersSupplyCrate = {
		BareMetal          = "", -- MT_Gemini_MillersSupplyCrate_BareMetal.obj
		CreamPlate         = "", -- MT_Gemini_MillersSupplyCrate_CreamPlate.obj
		DarkSteel          = "", -- MT_Gemini_MillersSupplyCrate_DarkSteel.obj
		PaintedSteel_Olive = "", -- MT_Gemini_MillersSupplyCrate_PaintedSteel_Olive.obj
	},
}

local LOOK = {
	AmberAccent        = { color = Color3.fromRGB(240, 130, 20), material = Enum.Material.SmoothPlastic },
	BareMetal          = { color = Color3.fromRGB(158, 163, 173), material = Enum.Material.Metal },
	BrassMetal         = { color = Color3.fromRGB(212, 175, 55), material = Enum.Material.Metal },
	CreamPlate         = { color = Color3.fromRGB(224, 214, 184), material = Enum.Material.SmoothPlastic },
	DarkRubber         = { color = Color3.fromRGB(23, 23, 26),   material = Enum.Material.SmoothPlastic },
	DarkSteel          = { color = Color3.fromRGB(41, 43, 56),   material = Enum.Material.Metal },
	PaintedSteel_Olive = { color = Color3.fromRGB(94, 104, 60),  material = Enum.Material.SmoothPlastic },
	PaintedSteel_Teal  = { color = Color3.fromRGB(46, 112, 92),  material = Enum.Material.SmoothPlastic },
	PaintedSteel_Torch = { color = Color3.fromRGB(140, 40, 30),  material = Enum.Material.SmoothPlastic },
}

local GEOMETRY = {
	CuttingTorch = {
		AmberAccent        = { size = Vector3.new(0.50, 0.71, 2.47), center = Vector3.new(0.12,  0.16, -0.50) },
		BareMetal          = { size = Vector3.new(0.45, 1.33, 2.01), center = Vector3.new(0.07, -0.19, -0.35) },
		BrassMetal         = { size = Vector3.new(0.22, 0.44, 0.53), center = Vector3.new(0.00,  0.27, -1.47) },
		DarkRubber         = { size = Vector3.new(0.44, 0.90, 0.72), center = Vector3.new(0.00, -0.17,  0.30) },
		PaintedSteel_Torch = { size = Vector3.new(0.46, 1.27, 1.97), center = Vector3.new(0.00, -0.07, -0.30) },
	},
	ScrapSortingBin = {
		AmberAccent       = { size = Vector3.new(2.70, 1.00, 0.08), center = Vector3.new(0.00, 1.95, -2.24) },
		BareMetal         = { size = Vector3.new(2.52, 0.82, 0.04), center = Vector3.new(0.00, 1.95, -2.30) },
		DarkSteel         = { size = Vector3.new(6.72, 3.30, 4.72), center = Vector3.new(0.00, 1.65,  0.00) },
		PaintedSteel_Teal = { size = Vector3.new(6.60, 2.55, 4.40), center = Vector3.new(0.00, 1.83,  0.00) },
	},
	MillersSupplyCrate = {
		BareMetal          = { size = Vector3.new(3.72, 0.10, 1.24), center = Vector3.new(0.00, 2.53,  0.00) },
		CreamPlate         = { size = Vector3.new(1.60, 0.64, 0.04), center = Vector3.new(0.00, 1.10, -1.98) },
		DarkSteel          = { size = Vector3.new(4.00, 3.40, 4.00), center = Vector3.new(0.00, 1.70,  0.00) },
		PaintedSteel_Olive = { size = Vector3.new(3.84, 3.00, 3.84), center = Vector3.new(0.00, 1.74,  0.00) },
	},
}

local container = Workspace:FindFirstChild("MT_Gemini_Props_Preview")
if container then
	container:Destroy()
end
container = Instance.new("Folder")
container.Name = "MT_Gemini_Props_Preview"
container.Parent = Workspace

local function buildAsset(assetName: string, rootCFrame: CFrame, asTool: boolean): Instance
	local rootObj: Instance
	local anchorPart: BasePart

	if asTool then
		local tool = Instance.new("Tool")
		tool.Name = "MT_Gemini_" .. assetName
		tool.Grip = CFrame.new(0, 0, 0)
		tool.CanBeDropped = false
		tool.Parent = container

		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(0.45, 0.90, 0.65)
		handle.CFrame = rootCFrame
		handle.Transparency = 1
		handle.CanCollide = false
		handle.Massless = true
		handle.Parent = tool

		local nozzle = Instance.new("Attachment")
		nozzle.Name = "NozzleAnchor"
		nozzle.Position = Vector3.new(0.00, 0.09, -1.71)
		nozzle.Orientation = Vector3.new(-35, 0, 0)
		nozzle.Parent = handle

		rootObj = tool
		anchorPart = handle
	else
		local model = Instance.new("Model")
		model.Name = "MT_Gemini_" .. assetName
		model.Parent = container

		local pivot = Instance.new("Part")
		pivot.Name = "RootPivot"
		pivot.Size = Vector3.new(0.2, 0.2, 0.2)
		pivot.CFrame = rootCFrame
		pivot.Anchored = true
		pivot.Transparency = 1
		pivot.CanCollide = false
		pivot.Parent = model

		model.PrimaryPart = pivot
		rootObj = model
		anchorPart = pivot
	end

	local parts = GEOMETRY[assetName]
	local ids = IDS[assetName]
	for partName, spec in pairs(parts) do
		local id = ids[partName]
		local look = LOOK[partName]
		local mp: BasePart
		if id ~= "" then
			mp = InsertService:CreateMeshPartAsync(id, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
		else
			mp = Instance.new("Part")
		end
		mp.Name = partName
		mp.Size = spec.size
		mp.CFrame = rootCFrame * CFrame.new(spec.center)
		mp.Color = look.color
		mp.Material = look.material
		mp.CanCollide = false
		mp.Massless = true
		mp.Anchored = not asTool
		mp.Parent = rootObj

		if asTool then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = anchorPart
			weld.Part1 = mp
			weld.Parent = mp
		end
	end

	return rootObj
end

buildAsset("CuttingTorch", CFrame.new(-8, 4, 0), true)
buildAsset("ScrapSortingBin", CFrame.new(0, 0, 0), false)
buildAsset("MillersSupplyCrate", CFrame.new(9, 0, 0), false)
print("[MT_Gemini] Built 3 prop previews under Workspace.MT_Gemini_Props_Preview")
