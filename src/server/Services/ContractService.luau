--!strict
-- ContractService: per-player timed delivery contracts from the town Contract Board.
-- The server rolls, validates and pays everything. Contracts are not saved (they regenerate on join);
-- only stats.contractsDone is persisted. Spec: docs/PLANNER.md item 2.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Contracts = require(ReplicatedStorage.Shared.Config.Contracts)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local TruckStock = require(script.Parent.TruckStock)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local ProgressionService = require(script.Parent.ProgressionService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Range = require(script.Parent.Parent.Util.Range)
local Validate = require(script.Parent.Parent.Util.Validate)

local ContractService = {}

export type Contract = {
	id: number,
	material: string,
	qty: number,
	reward: number,
	expiresAt: number,
}

local active: { [Player]: { Contract } } = {}
local lastId = 0

local function tierOf(data: any): number
	return require(game:GetService("ReplicatedStorage").Shared.Config.Tiers).of(data.unlocks)
end

local function roll(tier: number): Contract
	local pool = Contracts.poolForTier(tier)
	local materialId = pool[math.random(1, #pool)]
	local def = Materials[materialId]
	local lo, hi = Contracts.qtyRange(def.weight, tier)
	local qty = math.random(lo, hi)
	lastId += 1
	return {
		id = lastId,
		material = materialId,
		qty = qty,
		reward = Contracts.reward(def.rawValue, def.weight, qty, tier),
		expiresAt = os.time() + Contracts.EXPIRY_SECONDS,
	}
end

local function pushState(player: Player, open: boolean)
	local list = active[player]
	if not list then
		return
	end
	local now = os.time()
	local out = {}
	for _, c in list do
		table.insert(out, {
			id = c.id,
			materialId = c.material,
			qty = c.qty,
			reward = c.reward,
			secondsLeft = math.max(0, c.expiresAt - now),
		})
	end
	Remotes.get("ContractState"):FireClient(player, { open = open, contracts = out })
end

-- Drops expired contracts and tops the list back up to COUNT. Returns true if anything changed.
local function refill(player: Player): boolean
	local data = DataService.get(player)
	local list = active[player]
	if not data or not list then
		return false
	end
	local changed = false
	local now = os.time()
	for i = #list, 1, -1 do
		if list[i].expiresAt <= now then
			table.remove(list, i)
			changed = true
		end
	end
	while #list < Contracts.COUNT do
		table.insert(list, roll(tierOf(data)))
		changed = true
	end
	return changed
end

function ContractService.open(player: Player)
	if active[player] then
		refill(player)
		pushState(player, true)
	end
end

function ContractService.deliver(player: Player, id: unknown): (boolean, string?)
	local data = DataService.get(player)
	local list = active[player]
	if not data or not list then
		return false, "no_profile"
	end
	local contractId = Validate.number(id, 1, 2147483647, true)
	if not contractId then
		return false, "bad_args"
	end
	local index: number? = nil
	for i, offer in list do
		if offer.id == contractId then
			index = i
			break
		end
	end
	if not index then
		pushState(player, false)
		return false, "changed"
	end
	local contract = list[index]
	if contract.expiresAt <= os.time() then
		refill(player)
		pushState(player, false)
		return false, "expired"
	end
	if not TruckStock.take(player, data, contract.material, contract.qty) then
		return false, "missing_materials"
	end
	Ledger.source(player, "contract", contract.reward)
	Ledger.funnel(player, 5)
	data.stats.totalEarned += contract.reward
	data.stats.contractsDone = (data.stats.contractsDone or 0) + 1
	DataService.markDirty(player)
	table.remove(list, index)
	refill(player)
	NotifyService.send(player, string.format("Contract complete! +$%d", contract.reward))
	ObjectiveService.report(player, "first_contract")
	ProgressionService.check(player)
	pushState(player, false)
	return true, nil
end

local DELIVER_TEXT = {
	expired = "That contract expired",
	changed = "That contract is no longer on the board",
	missing_materials = "Not enough in your hands and your parked truck",
	bad_args = "Invalid contract",
	no_profile = "Your data is still loading",
	too_far = "Walk back to the Contract Board to deliver",
}

function ContractService.start()
	local function onAdded(player: Player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(0.25)
			end
			if player.Parent then
				active[player] = {}
				refill(player)
				pushState(player, false)
			end
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		active[player] = nil
	end)

	-- Expire and refill every few seconds so the board never shows a dead contract for long.
	task.spawn(function()
		while true do
			task.wait(5)
			for player in active do
				if refill(player) then
					pushState(player, false)
				end
			end
		end
	end)

	Remotes.get("DeliverContract").OnServerEvent:Connect(function(player: Player, id: unknown)
		if not RateLimit.allow(player, "DeliverContract") then
			return
		end
		if not Range.near(player, Range.BOARD_TAG) then
			NotifyService.send(player, DELIVER_TEXT.too_far)
			return
		end
		local ok, reason = ContractService.deliver(player, id)
		if not ok then
			NotifyService.send(player, DELIVER_TEXT[reason or ""] or "Can't deliver that")
		end
	end)
end

-- Studio-only helpers for tests: force-expire one contract, or reroll all of them.
function ContractService.devExpire(player: Player, index: number)
	local list = active[player]
	if list and list[index] then
		list[index].expiresAt = os.time() - 1
	end
end

function ContractService.devReroll(player: Player)
	local data = DataService.get(player)
	if data then
		active[player] = {}
		refill(player)
		pushState(player, false)
	end
end

function ContractService.devList(player: Player): { Contract }
	return active[player] or {}
end

return ContractService
