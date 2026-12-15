--!strict
-- ConvoyService (planner X, v2 in docs/DESIGN/CONVOYS_V2.md): one public convoy order per server, too heavy for one
-- truck. A Convoy board next to the Contract Board shows progress; "Contribute" takes as much of the ordered material
-- from the player's hands or parked truck as is still needed and credits its weight to the player's UserId. When the
-- order is full, the reward splits by delivered weight (Contracts.convoySplit) to contributors who are online.
-- If it expires unfinished, contributors get CONVOY_PARTIAL of the delivered share. A new order follows.
-- A contributor who leaves is settled at once at the partial rate and paid on their next join (kept in their save for
-- 24 h, capped at one order). Their weight stays in the order so nobody else's share changes.
-- Flag convoyV2 (off) adds: up to 3 materials per order, an order that grows with the players here, a team bonus,
-- a payout receipt and a ConvoyState remote for the UI (the screen is Gemini's). With the flag off an order has one
-- material and nothing is sent, exactly as before.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Contracts = require(game.ReplicatedStorage.Shared.Config.Contracts)
local Convoys = require(game.ReplicatedStorage.Shared.Config.Convoys)
local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local TruckStock = require(script.Parent.TruckStock)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local JobService = require(script.Parent.JobService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local ConvoyService = {}

type Order = {
	lines: { Convoys.Line },
	reward: number, -- base reward; the team bonus is added when the order is delivered
	expiresAt: number,
	byUser: { [number]: number }, -- userId -> delivered weight
	names: { [number]: string }, -- userId -> display name, for the receipt
	departed: number, -- delivered weight of players already settled when they left
	departedMembers: number, -- how many of them delivered enough to count for the team bonus
}

local PENDING_SECONDS = 24 * 3600
local BROADCAST_EVERY = 5 -- seconds between ConvoyState refreshes (the countdown)

local BOARD_POS = Vector3.new(14, 0, -55)
local order: Order? = nil
local label: TextLabel? = nil

local function v2(): boolean
	return Flags.enabled("convoyV2")
end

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
	local here = if v2() then #Players:GetPlayers() else 1
	local lines, reward = Convoys.build(
		averageTier(),
		here,
		function(lo: number, hi: number): number
			return math.random(lo, hi)
		end
	)
	return {
		lines = lines,
		reward = reward,
		expiresAt = os.time() + Contracts.CONVOY_SECONDS,
		byUser = {},
		names = {},
		departed = 0,
		departedMembers = 0,
	}
end

local function bonusNow(o: Order): number
	if not v2() then
		return 0
	end
	return Convoys.teamBonus(o.byUser, Convoys.orderWeight(o.lines), o.departedMembers)
end

-- The table the UI reads (ConvoyState). yourId adds that player's own weight and percent.
function ConvoyService.snapshot(yourId: number?): any
	local o = order
	if not o then
		return { open = false }
	end
	local lines = {}
	for _, line in o.lines do
		local m = Materials[line.material]
		table.insert(lines, {
			material = line.material,
			name = m.displayName,
			qty = line.qty,
			delivered = line.delivered,
			unitWeight = m.weight,
		})
	end
	local orderWeight = Convoys.orderWeight(o.lines)
	local delivered = Convoys.deliveredWeight(o.lines)
	local contributors = 0
	for _ in o.byUser do
		contributors += 1
	end
	local mine = if yourId then o.byUser[yourId] or 0 else 0
	return {
		open = true,
		lines = lines,
		orderWeight = orderWeight,
		deliveredWeight = delivered,
		reward = o.reward,
		bonusNow = bonusNow(o),
		bonusMax = Convoys.TEAM_BONUS_MAX,
		secondsLeft = math.max(0, o.expiresAt - os.time()),
		contributors = contributors,
		yourWeight = mine,
		yourPercent = if orderWeight > 0 then math.floor(100 * mine / orderWeight + 0.5) else 0,
	}
end

local function sendState(player: Player, extra: { [string]: any }?)
	local payload = ConvoyService.snapshot(player.UserId)
	if extra then
		for k, v in extra do
			payload[k] = v
		end
	end
	Remotes.get("ConvoyState"):FireClient(player, payload)
end

local function broadcast()
	if not v2() then
		return
	end
	for _, player in Players:GetPlayers() do
		sendState(player)
	end
end

local function refreshLabel()
	if not label or not order then
		return
	end
	local o = order :: Order
	local parts = {}
	for _, line in o.lines do
		table.insert(
			parts,
			string.format(
				"%s %d/%d",
				Materials[line.material].displayName,
				line.delivered,
				line.qty
			)
		)
	end
	local left = math.max(0, o.expiresAt - os.time())
	local bonus = bonusNow(o)
	label.Text = string.format(
		"CONVOY: %s\n%d kg  |  $%d split by weight%s\n%d:%02d left",
		table.concat(parts, " + "),
		Convoys.orderWeight(o.lines),
		o.reward,
		if v2() and bonus > 0
			then string.format("  |  team +%d%%", math.floor(bonus * 100 + 0.5))
			else "",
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
	local orderWeight = Convoys.orderWeight(o.lines)
	local bonus = if complete then bonusNow(o) else 0
	local total = if complete
		then Convoys.finalReward(o.reward, bonus)
		else Convoys.expiredPayout(o.reward, Convoys.deliveredWeight(o.lines), orderWeight)
	local rows = Convoys.rows(o.byUser, o.names, o.departed, total)
	local paid = payOut(o, total, if complete then "Convoy delivered" else "Convoy expired")
	if complete then
		for userId in paid do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				BadgeAwardService.award(player, "team_player")
			end
		end
	end
	if v2() then
		local receipt = { complete = complete, total = total, bonus = bonus, rows = rows }
		for userId in o.byUser do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				Remotes.get("ConvoyState"):FireClient(player, { open = false, receipt = receipt })
			end
		end
	end
	order = newOrder()
	refreshLabel()
	broadcast()
	return paid
end

-- Contribution from a real player. Returns units taken (all lines together).
function ConvoyService.contribute(player: Player): number
	local o = order
	local data = DataService.get(player)
	if not o or not data then
		return 0
	end
	local taken, tookWeight, summary = 0, 0, {}
	for _, line in o.lines do
		local need = line.qty - line.delivered
		local take = math.min(TruckStock.count(player, data, line.material), need)
		if take > 0 and TruckStock.take(player, data, line.material, take) then
			line.delivered += take
			taken += take
			tookWeight += take * Materials[line.material].weight
			table.insert(
				summary,
				string.format("%d %s", take, Materials[line.material].displayName)
			)
		end
	end
	if taken <= 0 then
		local needs = {}
		for _, line in o.lines do
			if line.delivered < line.qty then
				table.insert(needs, Materials[line.material].displayName)
			end
		end
		NotifyService.send(
			player,
			"The convoy needs " .. table.concat(needs, " or ") .. " in your hands or parked truck"
		)
		return 0
	end
	DataService.markDirty(player)
	o.byUser[player.UserId] = (o.byUser[player.UserId] or 0) + tookWeight
	o.names[player.UserId] = player.Name
	NotifyService.send(player, "Loaded " .. table.concat(summary, " and ") .. " onto the convoy")
	JobService.note(player, "convoy", nil, taken)
	local done = true
	for _, line in o.lines do
		if line.delivered < line.qty then
			done = false
		end
	end
	if done then
		finish(o, true)
	else
		refreshLabel()
		broadcast()
	end
	return taken
end

-- Runs before the leaving player's profile is saved.
local function settleLeaver(player: Player)
	local o = order
	local data = DataService.get(player)
	local weight = o and o.byUser[player.UserId]
	if not o or not data or not weight then
		return
	end
	local orderWeight = Convoys.orderWeight(o.lines)
	local amount = Convoys.leaverShare(o.reward, weight, orderWeight)
	o.byUser[player.UserId] = nil
	o.departed += weight
	if weight >= orderWeight * Convoys.MIN_SHARE_FOR_BONUS then
		o.departedMembers += 1 -- still counts toward the team bonus
	end
	if amount > 0 then
		local stats = data.stats :: any
		local held = if (stats.convoyPendingUntil or 0) > os.time()
			then stats.convoyPending or 0
			else 0
		stats.convoyPending = math.min(held + amount, math.max(held, o.reward))
		stats.convoyPendingUntil = os.time() + PENDING_SECONDS
		DataService.markDirty(player)
	end
	refreshLabel()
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
			if v2() then
				sendState(player) -- a late joiner sees the order at once
			end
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

local function devHook()
	-- DevConvoy(action, a, b): "credit" userId units (fake contributor, fills the first open line) | "complete" |
	-- "expire" | "split" (pure check) | "info".
	local dev = Instance.new("BindableEvent")
	dev.Name = "DevConvoy"
	dev.Parent = ServerStorage
	dev.Event:Connect(function(action: string, a: number?, b: number?)
		local o = order :: Order
		local result = ""
		if action == "credit" and a and b then
			local left = b
			for _, line in o.lines do
				local put = math.min(left, line.qty - line.delivered)
				if put > 0 then
					line.delivered += put
					left -= put
					o.byUser[a] = (o.byUser[a] or 0) + put * Materials[line.material].weight
					o.names[a] = "Dev" .. a
				end
			end
		elseif action == "split" then
			local s = Contracts.convoySplit({ [1] = 300, [2] = 100, [3] = 1 }, 1000)
			result = string.format("split 300/100/1 of 1000 -> %d %d %d", s[1], s[2], s[3])
		elseif action == "complete" or action == "expire" then
			local complete = action == "complete"
			local orderWeight = Convoys.orderWeight(o.lines)
			local total = if complete
				then Convoys.finalReward(o.reward, bonusNow(o))
				else Convoys.expiredPayout(
					o.reward,
					Convoys.deliveredWeight(o.lines),
					orderWeight
				)
			local rows = Convoys.rows(o.byUser, o.names, o.departed, total)
			local paid = finish(o, complete)
			local parts = {}
			for _, row in rows do
				table.insert(
					parts,
					string.format(
						"%d:%d%s",
						row.userId,
						row.amount,
						if paid[row.userId] then "(paid)" else ""
					)
				)
			end
			result = "shares " .. table.concat(parts, " ")
		end
		local cur = order :: Order
		local lines = {}
		for _, line in cur.lines do
			table.insert(lines, string.format("%s %d/%d", line.material, line.delivered, line.qty))
		end
		print(
			"[DevConvoy]",
			action,
			result,
			"| order",
			table.concat(lines, ", "),
			"reward",
			cur.reward,
			"bonus",
			bonusNow(cur)
		)
	end)
end

function ConvoyService.start()
	if not Flags.enabled("convoys") then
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
		local ticks = 0
		while true do
			task.wait(1)
			ticks += 1
			local o = order
			if o and os.time() >= o.expiresAt then
				finish(o, false)
			else
				refreshLabel()
				if ticks % BROADCAST_EVERY == 0 then
					broadcast()
				end
			end
		end
	end)
	if RunService:IsStudio() then
		devHook()
	end
end

return ConvoyService
