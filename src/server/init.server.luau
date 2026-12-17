--!strict
-- Server entry point. Services start in dependency order and remotes are wired here.

local Services = script.Services
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local ToolLadder = require(game.ReplicatedStorage.Shared.Config.ToolLadder)

local DataService = require(Services.DataService)
local ShopService = require(Services.ShopService)
local MachineService = require(Services.MachineService)
local NotifyService = require(Services.NotifyService)
local PlotService = require(Services.PlotService)
local ObjectiveService = require(Services.ObjectiveService)
local Machines = require(game.ReplicatedStorage.Shared.Config.Machines)
local RateLimit = require(script.Util.RateLimit)
local Range = require(script.Util.Range)

Remotes.init()
-- First, before anything can yield, so no character appears at the old pad.
require(script.SpawnPoint).place()
-- Map lane (docs/MAP_LANE.md): ground, roads, map edge. pcall so a map bug can never stop the game from starting.
local mapOk, mapErr = pcall(function()
	require(script.World.MapService).start()
end)
if not mapOk then
	warn("[MotorTycoon] MapService failed: " .. tostring(mapErr))
end
DataService.start()
require(Services.Ledger).start()
require(Services.TrophyCosmeticService).start() -- C181: top 3 weekly earners get trophy cosmetic reward
MachineService.start()
require(Services.VehicleService).start()
PlotService.start()
ObjectiveService.start()
require(Services.GuideService).start()
require(Services.LightingService).start()
require(Services.MudService).start()
require(Services.WeatherService).start()
require(Services.ContractService).start()
require(Services.BarnService).start()
require(Services.BarnKeyService).start()
require(Services.RollService).start()
require(Services.CodexService).start()
require(Services.WorldService).start()
require(Services.RegionSpawnService).start()
require(Services.TruckHelpService).start()
require(Services.MoveGuardService).start()
require(Services.ArrivalService).start()
require(Services.BadgeAwardService).start()
require(Services.CheckpointService).start()
require(Services.SettingsService).start()
require(Services.LightsService).start()
require(Services.FirstTipService).start()
require(Services.CodeService).start()
require(Services.HornService).start()
require(Services.EventService).start()
require(Services.NightWreckService).start()
require(Services.RivalsService).start() -- C180: rival scavengers (AI trucks race players)
require(Services.ConditionalWreckService).start()
require(Services.RestorationService).start() -- C178: 3-stage chassis restore
require(Services.ScrapRushService).start()
require(Services.BuriedCadillacService).start()
require(Services.GhostCarService).start()
require(Services.ShowroomService).start()
require(Services.RadioWreckService).start()
require(Services.ConvoyService).start()
require(Services.FriendsService).start()
require(Services.TowService).start()
require(Services.BundleService).start()
require(Services.PartWorldService).start()
require(Services.ShredService).start()
require(Services.RestoreService).start()
require(Services.SprintService).start()
require(Services.PermissionService).start()
require(Services.RecipeService).start()
require(Services.CrushService).start()
require(Services.WreckClassService).start()
require(Services.BuildService).start()
require(Services.WinchService).start()
require(Services.AuctionService).start()
require(Services.TradeService).start()
require(Services.ModerationService).start()
require(Services.DevQAService).start() -- C97, Studio only
require(Services.TimeTrialService).start()
require(Services.SkillService).start()
require(Services.YardCrewService).start()
require(Services.SeasonPassService).start() -- C112
require(Services.QuestService).start() -- C113
require(Services.LegacyService).start()
require(Services.DustbowlService).start()
require(Services.HealthService).start()
require(Services.LegendContractService).start()
require(Services.HappeningsService).start() -- C95, flag happenings
require(Services.CarShowService).start() -- C154, flag carShow, display only
require(Services.GoalsService).start() -- C187, flag goalsBoard
require(Services.WeeklyBoardService).start() -- C181, flag weeklyBoard
require(Services.JobService).start()

-- Every client -> server remote is rate limited (Util/RateLimit, docs/REMOTES.md) and validated here before
-- any service sees it.
local PURCHASE_TEXT = {
	bad_args = "Invalid request",
	unknown_shop = "Unknown shop",
	not_sold_here = "Not sold here",
	no_profile = "Your data is still loading",
	already_owned = "You already own that",
	locked = "Not unlocked yet",
	insufficient_funds = "Not enough money",
	too_far = "Walk back to the shop to buy that",
}

Remotes.get("Purchase").OnServerEvent
	:Connect(function(player: Player, shopId: unknown, itemId: unknown)
		if not RateLimit.allow(player, "Purchase") then
			return
		end
		if
			typeof(shopId) ~= "string"
			or typeof(itemId) ~= "string"
			or #shopId > 64
			or #itemId > 64
		then
			return
		end
		if not Range.near(player, Range.SHOP_TAG, shopId) then
			NotifyService.send(player, PURCHASE_TEXT.too_far)
			return
		end
		local result = ShopService.purchase(player, shopId, itemId)
		if result.ok then
			NotifyService.send(player, "Purchased!")
			PlotService.sendState(player)
			ObjectiveService.onPurchased(player, itemId :: string)
			ObjectiveService.sendState(player)
			if typeof(itemId) == "string" and Machines[itemId] then
				ObjectiveService.report(player, "buy_machine")
			end
			if itemId == "UtilityTrailer" then
				ObjectiveService.report(player, "buy_trailer")
			elseif itemId == "MetalPress" then
				ObjectiveService.report(player, "buy_press")
			elseif itemId == "HeavyPickup" or itemId == "Offroad4x4" or itemId == "Flatbed" then
				ObjectiveService.report(player, "buy_big_truck")
				pcall(
					function() -- C150: log-only telemetry, vehicle ids are our own catalogue names
						require(Services.TelemetryService).report(player, "vehicleBought", {
							vehicleId = itemId,
							tier = tonumber(player:GetAttribute("Tier")) or 0,
						})
					end
				)
			elseif
				itemId == "CuttingTorch"
				or itemId == "HandCart"
				or itemId == "MetalDetector"
				or ToolLadder.isRung(itemId)
			then
				ObjectiveService.report(player, "buy_tool")
			end
		else
			NotifyService.send(player, PURCHASE_TEXT[result.reason or ""] or "Purchase failed")
		end
	end)

if game:GetService("RunService"):IsStudio() then
	-- DevRemotes(player): print how many requests the rate limiter dropped and the flood flag.
	local dev = Instance.new("BindableEvent")
	dev.Name = "DevRemotes"
	dev.Parent = game:GetService("ServerStorage")
	dev.Event:Connect(function(player: Player)
		print(
			"[DevRemotes] dropped",
			RateLimit.dropped(player),
			"FloodFlag",
			player:GetAttribute("FloodFlag"),
			"flags logged",
			#RateLimit.flags
		)
	end)
end

print("[MotorTycoon] server started")
