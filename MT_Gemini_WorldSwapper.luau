--!strict
-- Motor Tycoon — Studio / Runtime World Building & Landmark Swapper
-- Replaces gray-box Westfield, Ironworks, Pine Ridge, and Speedway placeholder shells with assembled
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
	-- Westfield Trader Row & Fuel Station (front faces -Z toward HubStreet)
	{ grayboxName = "Building_MillersHardware",    category = "Buildings", assetName = "MT_Gemini_MillersHardware",       offset = Vector3.new(0, 0, 5) },
	{ grayboxName = "Building_IronworksEquipment", category = "Buildings", assetName = "MT_Gemini_IronworksEquipment",    offset = Vector3.new(0, 0, 6) },
	{ grayboxName = "Building_LocalScrapDealer",   category = "Buildings", assetName = "MT_Gemini_LocalScrapDealer",      offset = Vector3.new(0, 0, 4) },
	{ grayboxName = "Building_CountyTrailerSales", category = "Buildings", assetName = "MT_Gemini_CountyTrailerSales",    offset = Vector3.new(0, 0, 5) },
	{ grayboxName = "Building_WestfieldMotors",    category = "Buildings", assetName = "MT_Gemini_WestfieldMotors",       offset = Vector3.new(0, 0, 7) },
	{ grayboxName = "WestfieldFuel",               category = "Buildings", assetName = "MT_Gemini_WestfieldFuelStation",  offset = Vector3.zero },

	-- Ironworks District Landmarks
	{ grayboxName = "IronworksGateHouse",          category = "Buildings", assetName = "MT_Gemini_IronworksGateHouse",    offset = Vector3.zero },
	{ grayboxName = "IndustrialBuyerOffice",       category = "Buildings", assetName = "MT_Gemini_IndustrialBuyerOffice", offset = Vector3.zero },
	{ grayboxName = "Warehouse1",                  category = "Buildings", assetName = "MT_Gemini_IronworksWarehouse",    offset = Vector3.zero },
	{ grayboxName = "Warehouse2",                  category = "Buildings", assetName = "MT_Gemini_IronworksWarehouse",    offset = Vector3.zero },
	{ grayboxName = "Warehouse3",                  category = "Buildings", assetName = "MT_Gemini_IronworksWarehouse",    offset = Vector3.zero },

	-- Pine Ridge Landmarks
	{ grayboxName = "PineRidgeSawmill",            category = "Buildings", assetName = "MT_Gemini_PineRidgeSawmill",      offset = Vector3.zero },
	{ grayboxName = "AbandonedGarages",            category = "Buildings", assetName = "MT_Gemini_AbandonedGarageRow",    offset = Vector3.zero },
	{ grayboxName = "MerchantClearing",            category = "Buildings", assetName = "MT_Gemini_HiddenMerchantStand",   offset = Vector3.zero },

	-- Speedway, Town Square & Biome Landmarks
	{ grayboxName = "SpeedwayArch",                category = "SpeedwayStunt",  assetName = "MT_Gemini_SpeedwayStartArch", offset = Vector3.zero },
	{ grayboxName = "TownSquareGazebo",            category = "BiomeLandmarks", assetName = "MT_Gemini_TownClockGazebo",   offset = Vector3.zero },
	{ grayboxName = "FireLookout",                 category = "PineLogging",    assetName = "MT_Gemini_FireLookoutCabin",  offset = Vector3.zero },
	{ grayboxName = "LakeRustShack",               category = "CoastalMarina",  assetName = "MT_Gemini_BaitTackleShack",   offset = Vector3.zero },
	{ grayboxName = "WestfieldDiner",              category = "TownLife",       assetName = "MT_Gemini_RoadsideDiner",     offset = Vector3.zero },
	{ grayboxName = "WestfieldCarWash",            category = "TownLife",       assetName = "MT_Gemini_AutoCarWashBay",    offset = Vector3.zero },
	{ grayboxName = "RustyMileBridge",             category = "BridgesCrossings", assetName = "MT_Gemini_SteelTrussBridge", offset = Vector3.zero },
}

local KEEP_PART_PREFIXES = { "Sign", "Hub", "Prompt", "Spawn", "MerchantSpot", "LockedGate" }

local function shouldKeep(name: string): boolean
	for _, prefix in KEEP_PART_PREFIXES do
		if string.sub(name, 1, #prefix) == prefix then
			return true
		end
	end
	return false
end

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

	-- Hide legacy gray-box shell parts without touching Signs, Hubs, LockedGates, or ProximityPrompts
	for _, child in target:GetChildren() do
		if child:IsA("BasePart") and not shouldKeep(child.Name) then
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

print(string.format("MT_Gemini_WorldSwapper: Swapped %d/%d world buildings & landmarks cleanly.", swapped, #SWAPS))
