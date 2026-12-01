--!strict
-- MudService: builds the visible mud patches from Config/Terrain. The slowdown itself is applied
-- per vehicle in VehicleService (position is checked against the same config), so the patches here
-- are cosmetic slabs: thin, non-colliding, so wheels roll through them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Terrain = require(ReplicatedStorage.Shared.Config.Terrain)

local MudService = {}

function MudService.start()
	local folder = Instance.new("Folder")
	folder.Name = "MudPatches"
	folder.Parent = Workspace
	for _, p in Terrain.mudPatches do
		local slab = Instance.new("Part")
		slab.Name = "Mud_" .. p.name
		slab.Anchored = true
		slab.CanCollide = false
		slab.CanQuery = false
		slab.CanTouch = false
		slab.Material = Enum.Material.Mud
		slab.Color = Color3.fromRGB(84, 62, 42)
		slab.Size = Vector3.new(p.width, 0.3, p.depth)
		slab.Position = Vector3.new(p.x, 0.15, p.z)
		slab.Parent = folder
	end

	-- Weather grows the patches: resize each slab with the same scale the speed zone uses.
	local function applyScale()
		local scale = Workspace:GetAttribute("MudScale")
		local s = if typeof(scale) == "number" then scale else 1
		for _, p in Terrain.mudPatches do
			local slab = folder:FindFirstChild("Mud_" .. p.name)
			if slab and slab:IsA("BasePart") then
				slab.Size = Vector3.new(p.width * s, 0.3, p.depth * s)
			end
		end
	end
	Workspace:GetAttributeChangedSignal("MudScale"):Connect(applyScale)
	applyScale()
end

return MudService
