--!strict
-- Server entry point. Services start in dependency order and remotes are wired here.

local Services = script.Services
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)

local DataService = require(Services.DataService)
local SalvageService = require(Services.SalvageService)
local EconomyService = require(Services.EconomyService)
local ShopService = require(Services.ShopService)
local MachineService = require(Services.MachineService)
local NotifyService = require(Services.NotifyService)
local PlotService = require(Services.PlotService)
local ObjectiveService = require(Services.ObjectiveService)
local Machines = require(game.ReplicatedStorage.Shared.Config.Machines)

Remotes.init()
DataService.start()
MachineService.start()
require(Services.VehicleService).start()
PlotService.start()
ObjectiveService.start()
require(Services.LightingService).start()
require(Services.MudService).start()
require(Services.WeatherService).start()
require(Services.ContractService).start()
require(Services.BarnService).start()
require(Services.CodexService).start()
require(Services.WorldService).start()
require(Services.EventService).start()
require(Services.NightWreckService).start()
require(Services.ConditionalWreckService).start()
require(Services.ScrapRushService).start()
require(Services.BuriedCadillacService).start()
require(Services.GhostCarService).start()
require(Services.ShowroomService).start()
require(Services.RadioWreckService).start()
require(Services.BundleService).start()

local DISMANTLE_COOLDOWN = 0.4
local lastDismantle: { [Player]: number } = {}

Remotes.get("Dismantle").OnServerEvent:Connect(function(player: Player, object: unknown)
	local now = os.clock()
	if now - (lastDismantle[player] or 0) < DISMANTLE_COOLDOWN then
		return
	end
	lastDismantle[player] = now
	if typeof(object) == "Instance" then
		SalvageService.dismantleStep(player, object)
	end
end)

Remotes.get("SellAll").OnServerEvent:Connect(function(player: Player, materialId: unknown)
	if typeof(materialId) == "string" then
		EconomyService.sellAll(player, materialId)
	end
end)

local PURCHASE_TEXT = {
	bad_args = "Invalid request",
	unknown_shop = "Unknown shop",
	not_sold_here = "Not sold here",
	no_profile = "Your data is still loading",
	already_owned = "You already own that",
	locked = "Not unlocked yet",
	insufficient_funds = "Not enough money",
}

Remotes.get("Purchase").OnServerEvent
	:Connect(function(player: Player, shopId: unknown, itemId: unknown)
		local result = ShopService.purchase(player, shopId, itemId)
		if result.ok then
			NotifyService.send(player, "Purchased!")
			PlotService.sendState(player)
			if typeof(itemId) == "string" and Machines[itemId] then
				ObjectiveService.report(player, "buy_machine")
			end
			if itemId == "UtilityTrailer" then
				ObjectiveService.report(player, "buy_trailer")
			elseif itemId == "MetalPress" then
				ObjectiveService.report(player, "buy_press")
			elseif itemId == "HeavyPickup" or itemId == "Offroad4x4" then
				ObjectiveService.report(player, "buy_big_truck")
			elseif itemId == "CuttingTorch" or itemId == "HandCart" then
				ObjectiveService.report(player, "buy_tool")
			end
		else
			NotifyService.send(player, PURCHASE_TEXT[result.reason or ""] or "Purchase failed")
		end
	end)

Remotes.get("StartJob").OnServerEvent
	:Connect(function(player: Player, machineId: unknown, recipe: unknown, batches: unknown)
		MachineService.startJob(player, machineId, recipe, batches)
	end)

print("[MotorTycoon] server started")
