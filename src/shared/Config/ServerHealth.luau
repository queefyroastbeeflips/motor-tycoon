--!strict
-- C106 server health rules: pure checks the sweep service applies to a player's save data. Each returns the repaired
-- value or nil when nothing is wrong. Repairs are conservative (clamp, never invent).
local ServerHealth = {}

ServerHealth.MAX_MONEY = 1e12
ServerHealth.MAX_VEHICLES = 200
ServerHealth.MAX_BUSY_SECONDS = 120

-- Cash that is NaN, negative or absurd. Returns the fixed value or nil if fine.
function ServerHealth.fixMoney(money: any): number?
	if type(money) ~= "number" or money ~= money then
		return 0
	end
	if money < 0 then
		return 0
	end
	if money > ServerHealth.MAX_MONEY then
		return ServerHealth.MAX_MONEY
	end
	return nil
end

-- Unlock sets with more vehicle entries than the game has are only reported, never trimmed.
function ServerHealth.vehicleCountBad(unlocks: { [string]: boolean }, prefix: string): boolean
	local n = 0
	for k, v in unlocks do
		if v and string.sub(k, 1, #prefix) == prefix then
			n += 1
		end
	end
	return n > ServerHealth.MAX_VEHICLES
end

-- A busy flag set at `since` that has lasted too long is stuck.
function ServerHealth.stuck(since: number?, now: number): boolean
	return since ~= nil and now - since > ServerHealth.MAX_BUSY_SECONDS
end

-- Inventory quantities that are NaN or negative. Returns ids to remove.
function ServerHealth.badInventory(inv: { [string]: any }): { string }
	local out: { string } = {}
	for id, q in inv do
		if type(q) ~= "number" or q ~= q or q < 0 then
			table.insert(out, id)
		end
	end
	return out
end

return ServerHealth
