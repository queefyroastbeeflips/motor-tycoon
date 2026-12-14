--!strict
-- Motor Tycoon — Studio / Runtime World Building Swapper
-- Replaces gray-box Westfield, Ironworks, and Pine Ridge placeholder facades with assembled
-- enterable MT_Gemini_Assets models while preserving all gameplay ProximityPrompts, Hubs, and Signs.
-- Usage: Run MT_Gemini_MasterStudioImport.luau first so ServerStorage.MT_Gemini_Assets exists,
-- then run this script in Roblox Studio's Command Bar (or require it on server boot).

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local assetsRoot = ServerStorage:FindFirstChild("MT_Gemini_Assets")
assert(assetsRoot, "ServerStorage.MT_Gemini_Assets not found — run MT_Gemini_MasterStudioImport.luau first.")

local mapFolder = Workspace:FindFirstChild("Map")
local buildingsFolder = if mapFolder then mapFolder:FindFirstChild("Buildings") else nil
assert(buildingsFolder, "Workspace.Map.Buildings not found.")

type SwapSpec = {
	grayboxName: string,
	category: string,
	assetName: string,
	offset: Vector3?,
	yawDeg: number?,
}

local SWAPS: { SwapSpec } = {
	-- Westfield Trader Row (aligned to Westfield.luau front street facing -Z)
	{ grayboxName = "Building_MillersHardware",    category = "Buildings", assetName = "MT_Gemini_MillersHardware",    offset = Vector3.new(0, 0, 5) },
	{ grayboxName = "Building_IronworksEquipment", category = "Buildings", assetName = "MT_Gemini_IronworksEquipment", offset = Vector3.new(0, 0, 6) },
	{ grayboxName = "Building_LocalScrapDealer",   category = "Buildings", assetName = "MT_Gemini_LocalScrapDealer",   offset = Vector3.new(0, 0, 4) },
	{ grayboxName = "Building_CountyTrailerSales", category = "Buildings", assetName = "MT_Gemini_CountyTrailerSales", offset = Vector3.new(0, 0, 5) },
	{ grayboxName = "Building_WestfieldMotors",    category = "Buildings", assetName = "MT_Gemini_WestfieldMotors",    offset = Vector3.new(0, 0, 7) },
}

local HIDE_PARTS: { [string]: boolean } = {
	Body = true,
	Roof = true,
	Door = true,
	Window = true,
}

local swapped = 0
for _, spec in SWAPS do
	local target = buildingsFolder:FindFirstChild(spec.grayboxName)
	local catFolder = assetsRoot:FindFirstChild(spec.category)
	local template = if catFolder then catFolder:FindFirstChild(spec.assetName) else nil
	if not (target and target:IsA("Model") and template and template:IsA("Model")) then
		continue
	end

	local body = target:FindFirstChild("Body")
	local basePos = if body and body:IsA("BasePart")
		then Vector3.new(body.Position.X, 0, body.Position.Z)
		else Vector3.new(target:GetPivot().Position.X, 0, target:GetPivot().Position.Z)

	-- Hide legacy gray-box shell parts without touching Signs, Hubs, or ProximityPrompts
	for _, child in target:GetChildren() do
		if child:IsA("BasePart") and HIDE_PARTS[child.Name] then
			child.Transparency = 1
			child.CanCollide = false
			child.CanQuery = false
			child.CastShadow = false
		end
	end

	local existing = target:FindFirstChild(spec.assetName)
	if existing then
		existing:Destroy()
	end

	local clone = template:Clone()
	local cf = CFrame.new(basePos + (spec.offset or Vector3.zero))
		* CFrame.Angles(0, math.rad(spec.yawDeg or 0), 0)
	clone:PivotTo(cf)
	clone.Parent = target
	swapped += 1
end

print(string.format("MT_Gemini_WorldSwapper: Swapped %d/%d buildings cleanly.", swapped, #SWAPS))
