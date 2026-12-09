--!strict
-- MapService: owner of the world itself (map lane, docs/MAP_LANE.md). Started from init.server.luau with one line.
-- M1 builds, under Workspace.Map:
--   Ground   flat plates plus one colour overlay per region (World/Ground)
--   Roads    loop highway, Main Street and two dirt shortcuts (World/Roads, data in Config/Roads)
--   Edges    invisible fence around the 3000 x 3000 map and a kill floor far below
--   Buildings shop facades and the fuel station (M2; M3 and M4 add more), checked by MapAudit
--   Props     sidewalks, lamp posts, drums, gate signs
-- Studio only: DevMapAudit (PASS/FAIL for every anchor) and DevMapDrive (bot drives the loop).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Ground = require(script.Parent.Ground)
local MapAudit = require(script.Parent.MapAudit)
local MapDrive = require(script.Parent.MapDrive)
local Roads = require(script.Parent.Roads)
local Westfield = require(script.Parent.Westfield)
local Ironworks = require(script.Parent.Ironworks)
local PineRidge = require(script.Parent.PineRidge)
local Landmarks = require(script.Parent.LandmarkBuilder)
local LandmarkService = require(script.Parent.LandmarkService)
local Npcs = require(script.Parent.Npcs)
local TownSquare = require(script.Parent.TownSquare)
local Speedway = require(script.Parent.Speedway)
local LakeRust = require(script.Parent.LakeRust)
local StuntPark = require(script.Parent.StuntPark)
local LiveWorld = require(script.Parent.LiveWorld)
local GroundVariety = require(script.Parent.GroundVariety)
local RoadsideDetail = require(script.Parent.RoadsideDetail)
local DirtRoadDetail = require(script.Parent.DirtRoadDetail)
local ParkDetail = require(script.Parent.ParkDetail)
local StuntParkPlus = require(script.Parent.StuntParkPlus)
local BiomeDetail = require(script.Parent.BiomeDetail)
local RimDetail = require(script.Parent.RimDetail)
local QuarryDetail = require(script.Parent.QuarryDetail)
local SquareDetail = require(script.Parent.SquareDetail)
local CuriosityDetail = require(script.Parent.CuriosityDetail)
local RegionGateways = require(script.Parent.RegionGateways)
local InfieldDetail = require(script.Parent.InfieldDetail)
local EdgeRidge = require(script.Parent.EdgeRidge)
local FieldDetail = require(script.Parent.FieldDetail)
local DustbowlDetail = require(script.Parent.DustbowlDetail)
local SalvageSpots = require(script.Parent.SalvageSpots)
local CivicBoards = require(script.Parent.CivicBoards)
local SellPadCrane = require(script.Parent.SellPadCrane)
local ShowPads = require(script.Parent.ShowPads)
local QuestObjects = require(script.Parent.QuestObjects)
local RegionBeacons = require(script.Parent.RegionBeacons)
local TeardownSpot = require(script.Parent.TeardownSpot)
local CliffRails = require(script.Parent.CliffRails)
local RegionVariety = require(script.Parent.RegionVariety)
local RegionExtras = require(script.Parent.RegionExtras)
local CrusherQuarry = require(script.Parent.CrusherQuarry)
local SlagGorge = require(script.Parent.SlagGorge)
local OldSmokey = require(script.Parent.OldSmokey)
local Dustbowl = require(script.Parent.Dustbowl)
local Bogwater = require(script.Parent.Bogwater)
local WhiteoutValley = require(script.Parent.WhiteoutValley)
local SignPosts = require(script.Parent.SignPosts)
local Plates = require(script.Parent.Plates)
local Frontier = require(script.Parent.Frontier)
local Rescue = require(script.Parent.Rescue)
local StuntTest = require(script.Parent.StuntTest)

local MapService = {}

local EDGE_THICKNESS = 40
local EDGE_HEIGHT = 600
local EDGE_BOTTOM = -100

local mapFolder: Folder? = nil

local function wall(parent: Instance, name: string, size: Vector3, position: Vector3)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = true
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = size
	part.Position = position
	part.Parent = parent
end

-- Invisible fence (cars and players cannot leave the map) plus a kill floor for anything that gets under it.
local function buildEdges(parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "Edges"
	folder.Parent = parent

	local m = Regions.MAP
	local width = m.maxX - m.minX
	local depth = m.maxZ - m.minZ
	local cx = (m.minX + m.maxX) / 2
	local cz = (m.minZ + m.maxZ) / 2
	local midY = EDGE_BOTTOM + EDGE_HEIGHT / 2
	local t = EDGE_THICKNESS

	wall(
		folder,
		"Edge_North",
		Vector3.new(width + 2 * t, EDGE_HEIGHT, t),
		Vector3.new(cx, midY, m.maxZ + t / 2)
	)
	wall(
		folder,
		"Edge_South",
		Vector3.new(width + 2 * t, EDGE_HEIGHT, t),
		Vector3.new(cx, midY, m.minZ - t / 2)
	)
	wall(
		folder,
		"Edge_East",
		Vector3.new(t, EDGE_HEIGHT, depth),
		Vector3.new(m.maxX + t / 2, midY, cz)
	)
	wall(
		folder,
		"Edge_West",
		Vector3.new(t, EDGE_HEIGHT, depth),
		Vector3.new(m.minX - t / 2, midY, cz)
	)

	local killFloor = Instance.new("Part")
	killFloor.Name = "KillFloor"
	killFloor.Anchored = true
	killFloor.CanCollide = false
	killFloor.CanQuery = false
	killFloor.CanTouch = true
	killFloor.CastShadow = false
	killFloor.Transparency = 1
	killFloor.Size = Vector3.new(width + 400, 2, depth + 400)
	killFloor.Position = Vector3.new(cx, -150, cz)
	killFloor.Parent = folder
	CollectionService:AddTag(killFloor, "KillFloor")
	killFloor.Touched:Connect(function(hit: BasePart)
		local model = hit:FindFirstAncestorOfClass("Model")
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid.Health = 0
		end
	end)
end

function MapService.folder(): Folder?
	return mapFolder
end

function MapService.start()
	if mapFolder then
		return
	end
	local map = Instance.new("Folder")
	map.Name = "Map"
	map.Parent = Workspace
	mapFolder = map

	-- The Studio template baseplate (512 x 512) is replaced by the map ground; it is not in the repo.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate and baseplate:IsA("BasePart") then
		baseplate:Destroy()
	end

	Ground.build(map)
	local roadParts = Roads.build(map)
	buildEdges(map)

	local buildings = Instance.new("Folder")
	buildings.Name = "Buildings"
	buildings.Parent = map

	-- Westfield town decor (M2). A failure here must not take the ground and roads down with it.
	local townOk, townErr = pcall(Westfield.build, map)
	if not townOk then
		warn("[MapService] Westfield failed: " .. tostring(townErr))
	end

	-- Ironworks district (M3), also isolated.
	local industryOk, industryErr = pcall(Ironworks.build, map)
	if not industryOk then
		warn("[MapService] Ironworks failed: " .. tostring(industryErr))
	end

	-- Pine Ridge forest region (M4), also isolated.
	local forestOk, forestErr = pcall(PineRidge.build, map)
	if not forestOk then
		warn("[MapService] PineRidge failed: " .. tostring(forestErr))
	end

	-- Nine landmarks (M5) and their discovery, also isolated.
	local landmarksOk, landmarksErr = pcall(Landmarks.build, map)
	if not landmarksOk then
		warn("[MapService] Landmarks failed: " .. tostring(landmarksErr))
	end
	local serviceOk, serviceErr = pcall(LandmarkService.start)
	if not serviceOk then
		warn("[MapService] LandmarkService failed: " .. tostring(serviceErr))
	end

	-- Road signs with distances, the radio sign and the blank square marker (M7, M6).
	local signsOk, signsErr = pcall(SignPosts.build, map)
	if not signsOk then
		warn("[MapService] SignPosts failed: " .. tostring(signsErr))
	end

	-- Lake Rust (Session C).
	local lakeOk, lakeErr = pcall(LakeRust.build, map)
	if not lakeOk then
		warn("[MapService] LakeRust failed: " .. tostring(lakeErr))
	end

	-- Salvage Speedway (Session B).
	local speedwayOk, speedwayErr = pcall(Speedway.build, map)
	if not speedwayOk then
		warn("[MapService] Speedway failed: " .. tostring(speedwayErr))
	end

	-- Stunt Park (Session E).
	local stuntOk, stuntErr = pcall(StuntPark.build, map)
	if not stuntOk then
		warn("[MapService] StuntPark failed: " .. tostring(stuntErr))
	end

	-- Rail line, wind farm and balloons (Session E).
	local liveOk, liveErr = pcall(LiveWorld.build, map)
	if not liveOk then
		warn("[MapService] LiveWorld failed: " .. tostring(liveErr))
	end

	-- Ground variety: colour patches, flowers, boulders and stains (art pass, decor only).
	local varietyOk, varietyErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			GroundVariety.build(propsFolder)
		end
	end)
	if not varietyOk then
		warn("[MapService] GroundVariety failed: " .. tostring(varietyErr))
	end

	-- Telephone poles, reflector posts and mile markers along the highways (art pass).
	local roadsideOk, roadsideErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			RoadsideDetail.build(propsFolder)
		end
	end)
	if not roadsideOk then
		warn("[MapService] RoadsideDetail failed: " .. tostring(roadsideErr))
	end

	-- Wheel ruts, verge tufts, fences and hay along the dirt roads (art pass).
	local dirtOk, dirtErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			DirtRoadDetail.build(propsFolder)
		end
	end)
	if not dirtOk then
		warn("[MapService] DirtRoadDetail failed: " .. tostring(dirtErr))
	end

	-- Speedway tire wall, arch and billboards; Stunt Park bunting and cones (art pass).
	local parkOk, parkErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			ParkDetail.build(propsFolder)
		end
	end)
	if not parkOk then
		warn("[MapService] ParkDetail failed: " .. tostring(parkErr))
	end

	-- Stunt Park overhaul: distance posts, chevrons, return lane, bleachers, kerbs (needs StuntPark built first).
	local stuntPlusOk, stuntPlusErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			StuntParkPlus.build(propsFolder)
		end
	end)
	if not stuntPlusOk then
		warn("[MapService] StuntParkPlus failed: " .. tostring(stuntPlusErr))
	end

	-- Cacti, cattails, snow pines, charred trees: the outer regions' own plants and props (art pass).
	local biomeOk, biomeErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			BiomeDetail.build(propsFolder)
		end
	end)
	if not biomeOk then
		warn("[MapService] BiomeDetail failed: " .. tostring(biomeErr))
	end

	-- Safety fencing round the Crusher Pit and the Slag Gorge rims (art pass).
	local rimOk, rimErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			RimDetail.build(propsFolder)
		end
	end)
	if not rimOk then
		warn("[MapService] RimDetail failed: " .. tostring(rimErr))
	end

	-- Mountains and apron round the map edge (art pass).
	local edgeOk, edgeErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			EdgeRidge.build(propsFolder)
		end
	end)
	if not edgeOk then
		warn("[MapService] EdgeRidge failed: " .. tostring(edgeErr))
	end

	-- Speedway infield (art pass).
	local infieldOk, infieldErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			InfieldDetail.build(propsFolder)
		end
	end)
	if not infieldOk then
		warn("[MapService] InfieldDetail failed: " .. tostring(infieldErr))
	end

	-- Arches where highways enter a region (art pass).
	local gatewayOk, gatewayErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			RegionGateways.build(propsFolder)
		end
	end)
	if not gatewayOk then
		warn("[MapService] RegionGateways failed: " .. tostring(gatewayErr))
	end

	-- Odd things to find (art pass).
	local curiosityOk, curiosityErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			CuriosityDetail.build(propsFolder)
		end
	end)
	if not curiosityOk then
		warn("[MapService] CuriosityDetail failed: " .. tostring(curiosityErr))
	end

	-- Town Square surroundings (art pass).
	local squareDetailOk, squareDetailErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			SquareDetail.build(propsFolder)
		end
	end)
	if not squareDetailOk then
		warn("[MapService] SquareDetail failed: " .. tostring(squareDetailErr))
	end

	-- Guardrails on the raised mountain roads (art pass).
	local cliffRailsOk, cliffRailsErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			CliffRails.build(propsFolder)
		end
	end)
	if not cliffRailsOk then
		warn("[MapService] CliffRails failed: " .. tostring(cliffRailsErr))
	end

	-- Westfield farm-field touches (art pass).
	local fieldDetailOk, fieldDetailErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			FieldDetail.build(propsFolder)
		end
	end)
	if not fieldDetailOk then
		warn("[MapService] FieldDetail failed: " .. tostring(fieldDetailErr))
	end

	-- Dustbowl ghost-town frontage, well, wagon and skulls (art pass).
	local dustDetailOk, dustDetailErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			DustbowlDetail.build(propsFolder)
		end
	end)
	if not dustDetailOk then
		warn("[MapService] DustbowlDetail failed: " .. tostring(dustDetailErr))
	end

	-- Crusher Pit floor dressing (art pass).
	local quarryDetailOk, quarryDetailErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			QuarryDetail.build(propsFolder)
		end
	end)
	if not quarryDetailOk then
		warn("[MapService] QuarryDetail failed: " .. tostring(quarryDetailErr))
	end

	-- Region ground variety: patches and small props for the outer regions and open country (art pass 2).
	local regionVarietyOk, regionVarietyErr = pcall(function()
		local propsFolder = map:FindFirstChild("Props")
		if propsFolder then
			RegionVariety.build(propsFolder)
		end
	end)
	if not regionVarietyOk then
		warn("[MapService] RegionVariety failed: " .. tostring(regionVarietyErr))
	end

	local extrasOk, extrasErr = pcall(RegionExtras.build, map)
	if not extrasOk then
		warn("[MapService] RegionExtras failed: " .. tostring(extrasErr))
	end

	-- Crusher Quarry (Session E).
	local crusherQuarryOk, crusherQuarryErr = pcall(CrusherQuarry.build, map)
	if not crusherQuarryOk then
		warn("[MapService] CrusherQuarry failed: " .. tostring(crusherQuarryErr))
	end

	-- Slag Gorge and the Toll Bridge (Session E).
	local slagGorgeOk, slagGorgeErr = pcall(SlagGorge.build, map)
	if not slagGorgeOk then
		warn("[MapService] SlagGorge failed: " .. tostring(slagGorgeErr))
	end

	-- Old Smokey (Session E).
	local oldSmokeyOk, oldSmokeyErr = pcall(OldSmokey.build, map)
	if not oldSmokeyOk then
		warn("[MapService] OldSmokey failed: " .. tostring(oldSmokeyErr))
	end

	-- Dustbowl and Widowmaker Pass (Session E).
	local dustbowlOk, dustbowlErr = pcall(Dustbowl.build, map)
	if not dustbowlOk then
		warn("[MapService] Dustbowl failed: " .. tostring(dustbowlErr))
	end

	-- Bogwater (Session E).
	local bogwaterOk, bogwaterErr = pcall(Bogwater.build, map)
	if not bogwaterOk then
		warn("[MapService] Bogwater failed: " .. tostring(bogwaterErr))
	end

	-- Whiteout Valley (secret) (Session E).
	local whiteoutValleyOk, whiteoutValleyErr = pcall(WhiteoutValley.build, map)
	if not whiteoutValleyOk then
		warn("[MapService] WhiteoutValley failed: " .. tostring(whiteoutValleyErr))
	end

	-- The plate hunt: hidden collectibles, placed last so they sit on top of everything else.
	local platesOk, platesErr = pcall(Plates.build, map)
	if not platesOk then
		warn("[MapService] Plates failed: " .. tostring(platesErr))
	end

	-- Q26: closed-road barriers and hidden frontier plates behind Flags "frontier" (after the plates exist).
	local frontierOk, frontierErr = pcall(Frontier.build, map)
	if not frontierOk then
		warn("[MapService] Frontier failed: " .. tostring(frontierErr))
	end

	-- Q25: the way out of Slag Gorge.
	local rescueOk, rescueErr = pcall(Rescue.build, map)
	if not rescueOk then
		warn("[MapService] Rescue failed: " .. tostring(rescueErr))
	end

	local stuntTestOk, stuntTestErr = pcall(StuntTest.build)
	if not stuntTestOk then
		warn("[MapService] StuntTest failed: " .. tostring(stuntTestErr))
	end

	-- Town Square (Session B), before the people who stand in it.
	local squareOk, squareErr = pcall(TownSquare.build, map)
	if not squareOk then
		warn("[MapService] TownSquare failed: " .. tostring(squareErr))
	end

	-- People (story lane of the map): Dave and Pip for now, each isolated.
	local npcOk, npcErr = pcall(Npcs.build, map)
	if not npcOk then
		warn("[MapService] Npcs failed: " .. tostring(npcErr))
	end

	-- Update 1 props (map lane): leaderboard boards, Mayor Cho's job board, the Sell Pad crane.
	local civicOk, civicErr = pcall(CivicBoards.build, map)
	if not civicOk then
		warn("[MapService] CivicBoards failed: " .. tostring(civicErr))
	end
	local craneOk, craneErr = pcall(SellPadCrane.build, map)
	if not craneOk then
		warn("[MapService] SellPadCrane failed: " .. tostring(craneErr))
	end
	-- Update 2.5 props (map lane): Car Show pads in Town Square, one Garage Beacon per region.
	local padsOk, padsErr = pcall(ShowPads.build, map)
	if not padsOk then
		warn("[MapService] ShowPads failed: " .. tostring(padsErr))
	end
	local questOk, questErr = pcall(QuestObjects.build, map)
	if not questOk then
		warn("[MapService] QuestObjects failed: " .. tostring(questErr))
	end
	local beaconsOk, beaconsErr = pcall(RegionBeacons.build, map)
	if not beaconsOk then
		warn("[MapService] RegionBeacons failed: " .. tostring(beaconsErr))
	end
	local teardownOk, teardownErr = pcall(TeardownSpot.build, map)
	if not teardownOk then
		warn("[MapService] TeardownSpot failed: " .. tostring(teardownErr))
	end

	-- Salvage spots for the region spawner: last, so the ground raycast sees every building and prop.
	local spotsOk, spotsResult = pcall(SalvageSpots.build, map)
	if spotsOk then
		local line = {}
		for _, zone in SalvageSpots.ZONES do
			table.insert(line, string.format("%s %d", zone.id, (spotsResult :: any)[zone.id] or 0))
		end
		print("[MapService] salvage spots: " .. table.concat(line, ", "))
	else
		warn("[MapService] SalvageSpots failed: " .. tostring(spotsResult))
	end

	Workspace:SetAttribute("MapVersion", "M6")
	print(string.format("[MapService] map built: %d road parts", roadParts))

	if RunService:IsStudio() then
		MapAudit.installHook()
		MapDrive.installHook()
		-- Acceptance test: failures and the summary print a few seconds after start.
		task.delay(3, function()
			MapAudit.run(false)
		end)
	end
end

return MapService
