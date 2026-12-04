--!strict
-- TruckStock: materials in a pickup parked next to its owner count as theirs to spend (dealer, machines, contracts,
-- convoy, barn). Without this the on-foot carry limit would cap every sale and job, since Unload only fills your hands.
-- Requires no other service, so any service can use it. VehicleService supplies the truck, CargoService the refresh.

local TruckStock = {}

TruckStock.REACH = 30 -- studs from the player to the truck chassis

TruckStock.vehicleOf = nil :: ((Player) -> any)?
TruckStock.onChanged = nil :: ((any) -> ())?

-- The player's own truck if it is close enough, else nil.
function TruckStock.nearby(player: Player): any
	local vehicle = TruckStock.vehicleOf and TruckStock.vehicleOf(player)
	local chassis = vehicle and vehicle.model.PrimaryPart
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if
		not chassis
		or not root
		or (root.Position - chassis.Position).Magnitude > TruckStock.REACH
	then
		return nil
	end
	return vehicle
end

function TruckStock.count(player: Player, data: any, materialId: string): number
	local vehicle = TruckStock.nearby(player)
	return (data.inventory[materialId] or 0)
		+ (if vehicle then vehicle.cargo[materialId] or 0 else 0)
end

-- Takes `qty` from the hands first, then the truck. All or nothing, no yields. The caller marks the profile dirty.
function TruckStock.take(player: Player, data: any, materialId: string, qty: number): boolean
	if qty <= 0 or qty ~= math.floor(qty) or TruckStock.count(player, data, materialId) < qty then
		return false
	end
	local fromHands = math.min(qty, data.inventory[materialId] or 0)
	if fromHands > 0 then
		local left = data.inventory[materialId] - fromHands
		data.inventory[materialId] = if left > 0 then left else nil
	end
	local rest = qty - fromHands
	if rest > 0 then
		local vehicle = TruckStock.nearby(player)
		local left = vehicle.cargo[materialId] - rest
		vehicle.cargo[materialId] = if left > 0 then left else nil
		if TruckStock.onChanged then
			TruckStock.onChanged(vehicle)
		end
	end
	return true
end

return TruckStock
