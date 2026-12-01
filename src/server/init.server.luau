--!strict
-- Server entry point. Services start in dependency order and remotes are wired here.

local Services = script.Services
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)

local DataService = require(Services.DataService)
local SalvageService = require(Services.SalvageService)
local EconomyService = require(Services.EconomyService)
local ShopService = require(Services.ShopService)
local MachineService = require(Services.MachineService)

DataService.start()
SalvageService.start()
require(Services.WorldService).start()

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

Remotes.get("Purchase").OnServerEvent
	:Connect(function(player: Player, shopId: unknown, itemId: unknown)
		ShopService.purchase(player, shopId, itemId)
	end)

Remotes.get("StartJob").OnServerEvent
	:Connect(function(player: Player, machineId: unknown, recipe: unknown, batches: unknown)
		MachineService.startJob(player, machineId, recipe, batches)
	end)

print("[MotorTycoon] server started")
