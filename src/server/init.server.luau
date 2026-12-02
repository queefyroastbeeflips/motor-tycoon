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
local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local RateLimit = require(script.Util.RateLimit)
local Validate = require(script.Util.Validate)

Remotes.init()
-- Map lane (docs/MAP_LANE.md): ground, roads, map edge. pcall so a map bug can never stop the game from starting.
local mapOk, mapErr = pcall(function()
	require(script.World.MapService).start()
end)
if not mapOk then
	warn("[MotorTycoon] MapService failed: " .. tostring(mapErr))
end
DataService.start()
require(Services.Ledger).start()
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
require(Services.ConvoyService).start()
require(Services.TowService).start()
require(Services.BundleService).start()

-- Every client -> server remote is rate limited (Util/RateLimit, docs/REMOTES.md) and validated here before
-- any service sees it.
Remotes.get("Dismantle").OnServerEvent:Connect(function(player: Player, object: unknown)
	if not RateLimit.allow(player, "Dismantle") then
		return
	end
	local inst = Validate.instanceIn(object, workspace)
	if inst then
		SalvageService.dismantleStep(player, inst)
	end
end)

Remotes.get("SellAll").OnServerEvent:Connect(function(player: Player, materialId: unknown)
	if not RateLimit.allow(player, "SellAll") then
		return
	end
	local id = Validate.key(materialId, Materials)
	if id then
		EconomyService.sellAll(player, id)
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
			elseif
				itemId == "HeavyPickup"
				or itemId == "Offroad4x4"
				or itemId == "Flatbed"
			then
				ObjectiveService.report(player, "buy_big_truck")
			elseif
				itemId == "CuttingTorch"
				or itemId == "HandCart"
				or itemId == "MetalDetector"
			then
				ObjectiveService.report(player, "buy_tool")
			end
		else
			NotifyService.send(player, PURCHASE_TEXT[result.reason or ""] or "Purchase failed")
		end
	end)

Remotes.get("StartJob").OnServerEvent
	:Connect(function(player: Player, machineId: unknown, recipe: unknown, batches: unknown)
		if not RateLimit.allow(player, "StartJob") then
			return
		end
		local id = Validate.key(machineId, Machines)
		local r = Validate.number(recipe, 1, 16, true)
		local n = Validate.number(batches, 1, 100, true)
		if id and r and n then
			MachineService.startJob(player, id, r, n)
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
