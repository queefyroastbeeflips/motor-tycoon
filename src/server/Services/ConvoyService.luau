--!strict
-- ConvoyService (planner X): one public convoy order per server, too heavy for one truck. A Convoy board
-- next to the Contract Board shows progress; "Contribute" takes as much of the ordered material from the
-- player's inventory as is still needed and credits its weight to the player's UserId. When the order is
-- full, the reward splits by delivered weight (Contracts.convoySplit) to contributors who are online.
-- If it expires unfinished, contributors get CONVOY_PARTIAL of the delivered share. A new order follows.
-- A contributor who leaves is settled at once at the partial rate and paid on their next join (kept in their save for
-- 24 h, capped at one order). Their weight stays in the order so nobody else's share changes.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Contracts = require(game.ReplicatedStorage.Shared.Config.Contracts)
local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local TruckStock = require(script.Parent.TruckStock)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local ConvoyService = {}

type Order = {
	material: string,
	qty: number, -- units ordered
	delivered: number, -- units delivered
	reward: number,
	expiresAt: number,
	byUser: { [number]: number }, -- userId -> delivered weight
	departed: number, -- delivered weight of players already settled when they left
}

local PENDING_SECONDS = 24 * 3600

local BOARD_POS = Vector3.new(14, 0, -55)
local order: Order? = nil
local label: TextLabel? = nil

-- Average tier of the players here, so the order fits the server (ECONOMY_CHECK E6b).
local function averageTier(): number
	local Tiers = require(game.ReplicatedStorage.Shared.Config.Tiers)
	local sum, count = 0, 0
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data then
			sum += Tiers.of(data.unlocks)
			count += 1
		end
	end
	return if count > 0 then sum / count else 0
end

local function newOrder(): Order
	local material = Contracts.CONVOY_POOL[math.random(1, #Contracts.CONVOY_POOL)]
	local m = Materials[material]
	local minWeight, maxWeight = Contracts.convoyWeightRange(averageTier())
	local weight = math.random(minWeight, maxWeight)
	local qty = math.max(1, math.floor(weight / m.weight))
	return {
		material = material,
		qty = qty,
		delivered = 0,
		reward = math.ceil(qty * m.rawValue * Contracts.CONVOY_MULT),
		expiresAt = os.time() + Contracts.CONVOY_SECONDS,
		byUser = {},
		departed = 0,
	}
end

local function refreshLabel()
	if not label or not order then
		return
	end
	local o = order :: Order
	local m = Materials[o.material]
	local left = math.max(0, o.expiresAt - os.time())
	label.Text = string.format(
		"CONVOY: %d / %d %s\n%d kg  |  $%d split by weight\n%d:%02d left",
		o.delivered,
		o.qty,
		m.displayName,
		o.qty * m.weight,
		o.reward,
		left // 60,
		left % 60
	)
end

-- Pays `total` split by weight to online contributors. Returns userId -> amount actually paid.
local function payOut(o: Order, total: number, reason: string): { [number]: number }
	local weights = table.clone(o.byUser)
	if o.departed > 0 then
		weights[0] = o.departed -- nobody has userId 0: this share was already settled
	end
	local shares = Contracts.convoySplit(weights, total)
	local paid: { [number]: number } = {}
	for userId, amount in shares do
		local player = Players:GetPlayerByUserId(userId)
		if player and amount > 0 and Ledger.source(player, "contract", amount) then
			local data = DataService.get(player)
			if data then
				data.stats.totalEarned += amount
				DataService.markDirty(player)
			end
			paid[userId] = amount
			NotifyService.send(player, string.format("%s: your share +$%d", reason, amount))
		end
	end
	return paid
end

local function finish(o: Order, complete: boolean): { [number]: number }
	local paid
	if complete then
		paid = payOut(o, o.reward, "Convoy delivered")
		for userId in paid do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				BadgeAwardService.award(player, "team_player")
			end
		end
	else
		local total = math.floor(o.reward * (o.delivered / o.qty) * Contracts.CONVOY_PARTIAL)
		paid = payOut(o, total, "Convoy expired")
	end
	order = newOrder()
	refreshLabel()
	return paid
end

-- Contribution from a real player. Returns units taken.
function ConvoyService.contribute(player: Player): number
	local o = order
	local data = DataService.get(player)
	if not o or not data then
		return 0
	end
	local have = TruckStock.count(player, data, o.material)
	local need = o.qty - o.delivered
	local take = math.min(have, need)
	if take <= 0 then
		NotifyService.send(
			player,
			"The convoy needs "
				.. Materials[o.material].displayName
				.. " in your hands or parked truck"
		)
		return 0
	end
	TruckStock.take(player, data, o.material, take)
	DataService.markDirty(player)
	o.delivered += take
	o.byUser[player.UserId] = (o.byUser[player.UserId] or 0) + take * Materials[o.material].weight
	NotifyService.send(
		player,
		string.format("Loaded %d %s onto the convoy", take, Materials[o.material].displayName)
	)
	if o.delivered >= o.qty then
		finish(o, true)
	else
		refreshLabel()
	end
	return take
end

-- Runs before the leaving player's profile is saved.
local function settleLeaver(player: Player)
	local o = order
	local data = DataService.get(player)
	local weight = o and o.byUser[player.UserId]
	if not o or not data or not weight then
		return
	end
	local orderWeight = o.qty * Materials[o.material].weight
	local amount = math.floor(o.reward * (weight / orderWeight) * Contracts.CONVOY_PARTIAL)
	o.byUser[player.UserId] = nil
	o.departed += weight
	if amount <= 0 then
		return
	end
	local stats = data.stats :: any
	local held = if (stats.convoyPendingUntil or 0) > os.time() then stats.convoyPending or 0 else 0
	stats.convoyPending = math.min(held + amount, math.max(held, o.reward))
	stats.convoyPendingUntil = os.time() + PENDING_SECONDS
	DataService.markDirty(player)
end

local function payPending(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local stats = data.stats :: any
	local amount = stats.convoyPending
	if not amount then
		return
	end
	local expired = (stats.convoyPendingUntil or 0) <= os.time()
	if not expired then
		if not Ledger.source(player, "contract", amount) then
			return -- keep it for the next join
		end
		data.stats.totalEarned += amount
		NotifyService.send(player, string.format("Convoy share from last visit: +$%d", amount))
	end
	stats.convoyPending = nil
	stats.convoyPendingUntil = nil
	DataService.markDirty(player)
end

local function onJoin(player: Player)
	task.spawn(function()
		while player.Parent and not DataService.get(player) do
			task.wait(0.5)
		end
		if player.Parent then
			payPending(player)
		end
	end)
end

local function buildBoard()
	local board = Instance.new("Part")
	board.Name = "ConvoyBoard"
	board.Anchored = true
	board.Size = Vector3.new(10, 8, 1.5)
	board.Color = Color3.fromRGB(70, 90, 120)
	board.Material = Enum.Material.Wood
	board.Position = BOARD_POS + Vector3.new(0, 4, 0)
	board.Parent = Workspace
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 78)
	gui.StudsOffset = Vector3.new(0, 6, 0)
	gui.MaxDistance = 45 -- clean screen: the order text only shows near the board, not over the whole town
	gui.Parent = board
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 0.3
	t.BackgroundColor3 = Color3.fromRGB(20, 30, 45)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	local cap = Instance.new("UITextSizeConstraint")
	cap.MaxTextSize = 16 -- stops TextScaled growing until the first line wraps
	cap.Parent = t
	t.Parent = gui
	label = t
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Contribute"
	prompt.ObjectText = "Convoy"
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = board
	RateLimit.connectPrompt(prompt, "ConvoyService.contribute", function(player: Player)
		ConvoyService.contribute(player)
	end)
end

function ConvoyService.start()
	if not require(script.Parent.Parent.Flags).enabled("convoys") then
		return -- kill switch (Flags.convoys)
	end
	order = newOrder()
	buildBoard()
	refreshLabel()
	DataService.onBeforeRelease(settleLeaver)
	Players.PlayerAdded:Connect(onJoin)
	for _, player in Players:GetPlayers() do
		onJoin(player)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local o = order
			if o and os.time() >= o.expiresAt then
				finish(o, false)
			else
				refreshLabel()
			end
		end
	end)
	if RunService:IsStudio() then
		-- DevConvoy(action, a, b): "credit" userId units (fake contributor) | "complete" | "expire" |
		-- "split" (pure check) | "info".
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevConvoy"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(action: string, a: number?, b: number?)
			local o = order :: Order
			local result = ""
			if action == "credit" and a and b then
				o.delivered += b
				o.byUser[a] = (o.byUser[a] or 0) + b * Materials[o.material].weight
			elseif action == "split" then
				local s = Contracts.convoySplit({ [1] = 300, [2] = 100, [3] = 1 }, 1000)
				result = string.format("split 300/100/1 of 1000 -> %d %d %d", s[1], s[2], s[3])
			elseif action == "complete" or action == "expire" then
				local before = table.clone(o.byUser)
				local paid = finish(o, action == "complete")
				local shares = Contracts.convoySplit(
					before,
					if action == "complete"
						then o.reward
						else math.floor(
							o.reward * (o.delivered / o.qty) * Contracts.CONVOY_PARTIAL
						)
				)
				local parts = {}
				for id, amt in shares do
					table.insert(
						parts,
						string.format("%d:%d%s", id, amt, if paid[id] then "(paid)" else "")
					)
				end
				result = "shares " .. table.concat(parts, " ")
			end
			local cur = order :: Order
			print(
				"[DevConvoy]",
				action,
				result,
				"| order",
				cur.material,
				cur.delivered .. "/" .. cur.qty,
				"reward",
				cur.reward
			)
		end)
	end
end

return ConvoyService
