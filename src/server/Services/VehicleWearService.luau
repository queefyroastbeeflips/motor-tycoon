--!strict
-- VehicleWearService (C108, flag vehicleWear): per-vehicle wear in data.wear (schema v17). Wear grows with hauled kg,
-- slows the truck a little (never undriveable) and is repaired at the garage for a Ledger sink. Callers: the hauling
-- code calls add(); the vehicle speed code multiplies by speedFactor(); the garage UI calls repair().
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local VehicleWear = require(ReplicatedStorage.Shared.Config.VehicleWear)

local VehicleWearService = {}

function VehicleWearService.get(player: Player, vehicleId: string): number
	local data: any = DataService.get(player)
	local w = if data and data.wear then data.wear[vehicleId] else nil
	return if type(w) == "number" then w else 0
end

function VehicleWearService.add(
	player: Player,
	vehicleId: string,
	kg: number,
	mud: boolean,
	storm: boolean,
	towing: boolean
): number
	if not Flags.enabled("vehicleWear") then
		return 0
	end
	local data: any = DataService.get(player)
	if not data then
		return 0
	end
	local now =
		VehicleWear.addWear(VehicleWearService.get(player, vehicleId), kg, mud, storm, towing)
	data.wear[vehicleId] = now
	DataService.markDirty(player)
	return now
end

function VehicleWearService.speedFactor(player: Player, vehicleId: string): number
	if not Flags.enabled("vehicleWear") then
		return 1
	end
	return VehicleWear.speedFactor(VehicleWearService.get(player, vehicleId))
end

-- Repairs one vehicle fully. Returns (ok, billOrReason). Nothing changes if the player cannot pay.
function VehicleWearService.repair(
	player: Player,
	vehicleId: string,
	vehiclePrice: number
): (boolean, any)
	if not Flags.enabled("vehicleWear") then
		return false, "off"
	end
	local data: any = DataService.get(player)
	local wear = VehicleWearService.get(player, vehicleId)
	if not data or wear <= 0 then
		return false, "none"
	end
	local bill = VehicleWear.repairBill(vehiclePrice, wear)
	if bill > 0 and not Ledger.sink(player, "vehicle_repair", bill) then
		return false, "money"
	end
	data.wear[vehicleId] = nil
	DataService.markDirty(player)
	return true, bill
end

return VehicleWearService
