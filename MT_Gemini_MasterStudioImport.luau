--!strict
-- Motor Tycoon — Unified Master Roblox Studio Assembler (All 23 Release-Ready Assets)
-- Place MT_Gemini_MasterCatalog.luau in ReplicatedStorage (or ServerStorage), fill in rbxassetid:// IDs,
-- and run this script in Roblox Studio's Command Bar to assemble every Prop, Building, Tool, and Yard Machine.

local InsertService = game:GetService("InsertService")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local catalogMod = ReplicatedStorage:FindFirstChild("MT_Gemini_MasterCatalog")
	or ServerStorage:FindFirstChild("MT_Gemini_MasterCatalog")
assert(catalogMod and catalogMod:IsA("ModuleScript"), "Put MT_Gemini_MasterCatalog ModuleScript in ReplicatedStorage or ServerStorage")
local Catalog = require(catalogMod) :: any

local rootFolder = ServerStorage:FindFirstChild("MT_Gemini_Assets") or Instance.new("Folder")
rootFolder.Name = "MT_Gemini_Assets"
rootFolder.Parent = ServerStorage

for name, spec in pairs(Catalog.ASSETS) do
	local catFolder = rootFolder:FindFirstChild(spec.category) or Instance.new("Folder")
	catFolder.Name = spec.category
	catFolder.Parent = rootFolder

	local container: Instance = if spec.isTool then Instance.new("Tool") else Instance.new("Model")
	container.Name = "MT_Gemini_" .. name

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

	local colPart: BasePart
	if spec.col.id ~= "" then
		colPart = InsertService:CreateMeshPartAsync(spec.col.id, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.RenderFidelity.Performance)
		colPart.Size = spec.col.size
	else
		colPart = Instance.new("Part")
		colPart.Size = spec.col.size
	end
	colPart.Name = "Collision"
	colPart.CFrame = root.CFrame * CFrame.new(spec.col.center)
	colPart.Transparency = 1
	colPart.CanCollide = not spec.isTool
	colPart.Anchored = not spec.isTool
	colPart.Massless = spec.isTool
	colPart.Parent = container
	local cw = Instance.new("WeldConstraint")
	cw.Part0 = root
	cw.Part1 = colPart
	cw.Parent = colPart

	for partName, pspec in pairs(spec.parts) do
		local look = Catalog.LOOK[partName] or { color = Color3.fromRGB(160, 160, 160), material = Enum.Material.SmoothPlastic }
		local mp: BasePart
		if pspec.id ~= "" then
			mp = InsertService:CreateMeshPartAsync(pspec.id, Enum.CollisionFidelity.Box, Enum.RenderFidelity.Automatic)
			mp.Size = pspec.size
		else
			mp = Instance.new("Part")
			mp.Size = pspec.size
		end
		mp.Name = partName
		mp.CFrame = root.CFrame * CFrame.new(pspec.center)
		mp.Color = look.color
		mp.Material = look.material
		if look.transparency then
			mp.Transparency = look.transparency
		end
		mp.CanCollide = false
		mp.Anchored = not spec.isTool
		mp.Massless = spec.isTool
		mp.Parent = container

		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = mp
		w.Parent = mp
	end

	if spec.attachments then
		for attName, aspec in pairs(spec.attachments) do
			local att = Instance.new("Attachment")
			att.Name = attName
			att.Position = aspec.pos
			att.Orientation = aspec.rot
			att.Parent = root
		end
	end

	container.Parent = catFolder
end
print("Assembled all MT_Gemini_Assets into ServerStorage.MT_Gemini_Assets!")
