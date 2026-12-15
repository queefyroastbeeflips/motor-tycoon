-- Convoy v2 (docs/DESIGN/CONVOYS_V2.md): the pure rules, then the service with the flag on and off.
local Convoys = newServer({})("Convoys")
local Contracts = newServer({})("Contracts")
local Materials = newServer({})("Materials")

-- ---- pure rules ----
check(Convoys.lineCount(0, 1) == 1, "one line for one tier-0 player")
check(Convoys.lineCount(1, 1) == 2, "tier 1 adds a line")
check(Convoys.lineCount(0, 3) == 2, "three players add a line")
check(Convoys.lineCount(3, 6) == 3, "never more than three lines")
check(Convoys.sizeScale(1) == 1 and Convoys.sizeScale(0) == 1, "one player: normal size")
check(Convoys.sizeScale(3) == 1.5, "two extra players: +50%")
check(Convoys.sizeScale(30) == Convoys.SIZE_MAX, "capped at double")

local pool = Contracts.CONVOY_POOL
local lo = function(a)
	return a
end
local lines, reward = Convoys.build(0, 1, lo)
check(#lines == 1 and lines[1].material == pool[1], "v1 shape: one line")
local def = Materials[pool[1]]
check(lines[1].qty == math.floor(Contracts.CONVOY_MIN_WEIGHT / def.weight), "v1 quantity")
check(
	reward == math.ceil(lines[1].qty * def.rawValue * Contracts.CONVOY_MULT),
	"v1 reward unchanged"
)
local big = Convoys.build(1, 3, lo)
check(#big == 3, "three lines")
check(
	big[1].material ~= big[2].material
		and big[2].material ~= big[3].material
		and big[1].material ~= big[3].material,
	"lines ask for different materials"
)
local weightSum = Convoys.orderWeight(big)
local want = Contracts.convoyWeightRange(1) * Convoys.sizeScale(3)
check(weightSum <= want and weightSum > want * 0.9, "order weight follows tier and players")

check(Convoys.teamBonus({ [1] = 500 }, 1000) == 0, "alone: no bonus")
check(Convoys.teamBonus({ [1] = 100, [2] = 100 }, 1000) == 0.05, "two contributors: 5%")
check(Convoys.teamBonus({ [1] = 900, [2] = 10 }, 1000) == 0, "a token delivery does not count")
check(
	Convoys.teamBonus({ [1] = 100, [2] = 100, [3] = 100, [4] = 100, [5] = 100 }, 1000)
		== Convoys.TEAM_BONUS_MAX,
	"capped at 15%"
)
check(Convoys.teamBonus({ [1] = 100 }, 1000, 1) == 0.05, "a player who left still counts")
check(Convoys.finalReward(1000, 0.1) == 1100, "reward plus bonus")
check(Convoys.expiredPayout(1000, 400, 1000) == 200, "expired pays half of the delivered share")
check(Convoys.leaverShare(1000, 200, 1000) == 100, "leaver gets the partial rate")
check(
	Convoys.expiredPayout(1000, 400, 0) == 0 and Convoys.leaverShare(1000, 5, 0) == 0,
	"no divide by 0"
)

local rows = Convoys.rows({ [1] = 300, [2] = 100 }, { [1] = "Ann", [2] = "Bo" }, 100, 1000)
check(#rows == 3, "two players and the one who left")
check(rows[1].userId == 1 and rows[1].name == "Ann" and rows[1].percent == 60, "biggest first")
check(rows[1].amount == 600 and rows[2].amount == 200, "shares by weight of 1000")
local left
for _, r in rows do
	if r.leftEarly then
		left = r
	end
end
check(left and left.amount == 0 and left.name == "Left early", "settled share is not paid twice")

-- ---- the service ----
local function boot(flagOn, ids)
	local env = { online = {}, players = {}, profiles = {}, money = {}, sent = {} }
	local joined = signal()
	local flags = { convoys = true, convoyV2 = flagOn }
	for _, id in ids do
		local p = { UserId = id, Name = "P" .. id, Parent = true }
		env.online[id] = p
		env.players[id] = p
		env.profiles[id] = { inventory = {}, stats = { totalEarned = 0 }, unlocks = {} }
	end
	local Players = {
		PlayerAdded = joined,
		GetPlayers = function()
			local list = {}
			for _, p in env.online do
				table.insert(list, p)
			end
			table.sort(list, function(a, b)
				return a.UserId < b.UserId
			end)
			return list
		end,
		GetPlayerByUserId = function(_, id)
			return env.online[id]
		end,
	}
	local load = newServer({
		DataService = {
			get = function(p)
				return env.profiles[p.UserId]
			end,
			markDirty = function() end,
			onBeforeRelease = function(f)
				env.release = f
			end,
		},
		Ledger = {
			source = function(p, _, n)
				env.money[p.UserId] = (env.money[p.UserId] or 0) + n
				return true
			end,
		},
		NotifyService = { send = function() end },
		RateLimit = { connectPrompt = function() end },
		Remotes = {
			get = function(name)
				return {
					FireClient = function(_, p, payload)
						table.insert(env.sent, { id = p.UserId, name = name, payload = payload })
					end,
				}
			end,
		},
		Flags = {
			enabled = function(name)
				return flags[name] == true
			end,
		},
	}, { Players = Players, RunService = {
		IsStudio = function()
			return false
		end,
	} })
	env.Convoy = load("ConvoyService")
	env.Convoy.start()
	table.clear(spawned)
	env.join = function(id)
		local p = { UserId = id, Name = "P" .. id, Parent = true }
		env.online[id] = p
		env.players[id] = p
		env.profiles[id] = env.profiles[id]
			or { inventory = {}, stats = { totalEarned = 0 }, unlocks = {} }
		joined:Fire(p)
		for _, s in spawned do
			s[1](table.unpack(s[2]))
		end
		table.clear(spawned)
		return p
	end
	env.stockFraction = function(id, snap, fraction)
		for _, l in snap.lines do
			env.profiles[id].inventory[l.material] = math.floor(l.qty * fraction)
		end
	end
	env.stockAll = function(id)
		env.profiles[id] = env.profiles[id]
			or { inventory = {}, stats = { totalEarned = 0 }, unlocks = {} }
		for name in Materials do
			env.profiles[id].inventory[name] = 100000
		end
	end
	env.receiptFor = function(id)
		for _, s in env.sent do
			if s.id == id and s.payload.receipt then
				return s.payload.receipt
			end
		end
		return nil
	end
	return env
end

-- v2 on, three players: a two-material order, a team bonus, a receipt, a late joiner.
do
	local e = boot(true, { 1, 2, 3 })
	local snap = e.Convoy.snapshot(1)
	check(snap.open and #snap.lines == 2, "three players here: two materials")
	check(snap.orderWeight > Contracts.CONVOY_MIN_WEIGHT, "bigger than a solo order")
	local base, orderWeight = snap.reward, snap.orderWeight
	e.stockFraction(1, snap, 0.45)
	e.stockFraction(2, snap, 0.35)
	e.stockAll(3)
	check(e.Convoy.contribute(e.players[1]) > 0, "p1 loads")
	check(e.Convoy.contribute(e.players[2]) > 0, "p2 loads")
	local mid = e.Convoy.snapshot(2)
	check(mid.contributors == 2 and mid.bonusNow == 0.05, "two contributors: +5% shown")
	check(mid.yourWeight > 0 and mid.yourPercent > 0, "the player sees their own share")
	check(next(e.money) == nil, "nothing is paid before the order is full")
	check(e.Convoy.contribute(e.players[3]) > 0, "p3 finishes the order")
	local total = Convoys.finalReward(base, 0.1)
	local paid = (e.money[1] or 0) + (e.money[2] or 0) + (e.money[3] or 0)
	check(paid == total, "everyone online is paid exactly the reward plus 10%")
	check(e.money[1] > e.money[2] and e.money[2] > e.money[3], "paid by weight, biggest first")
	local receipt = e.receiptFor(2)
	check(receipt and receipt.complete and #receipt.rows == 3, "every contributor gets a receipt")
	check(
		receipt.total == total and math.abs(receipt.bonus - 0.1) < 1e-9,
		"receipt shows the total"
	)
	local sum = 0
	for _, r in receipt.rows do
		sum += r.amount
	end
	check(sum == total, "receipt rows add up")
	local after = e.Convoy.snapshot(1)
	check(after.open and after.lines[1].delivered == 0, "a new order follows")
	local before = #e.sent
	e.join(4)
	local last = e.sent[#e.sent]
	check(
		#e.sent > before and last.id == 4 and last.payload.open,
		"a late joiner is sent the order"
	)
	check(#last.payload.lines >= 1, "with its lines")
end

-- v2 on: a player leaves mid-job. They are settled at the partial rate, still count for the bonus.
do
	local e = boot(true, { 1, 2 })
	local snap = e.Convoy.snapshot(1)
	local base, orderWeight = snap.reward, snap.orderWeight
	e.stockFraction(1, snap, 0.3)
	e.stockFraction(2, snap, 0.3)
	e.stockAll(4)
	e.Convoy.contribute(e.players[1])
	local w1 = e.Convoy.snapshot(1).yourWeight
	e.release(e.players[1])
	e.online[1] = nil
	local owed = e.profiles[1].stats.convoyPending
	check(
		owed == Convoys.leaverShare(base, w1, orderWeight),
		"leaver owed the partial share, no bonus"
	)
	check(e.money[1] == nil, "nothing is paid while leaving")
	e.release(e.players[1]) -- a second release must not credit again
	check(e.profiles[1].stats.convoyPending == owed, "settling twice does not pay twice")
	e.Convoy.contribute(e.players[2])
	local w2 = e.Convoy.snapshot(2).yourWeight
	e.join(4)
	local deliveredBefore = e.Convoy.snapshot(4).deliveredWeight
	local w4 = orderWeight - deliveredBefore
	check(e.Convoy.contribute(e.players[4]) > 0, "p4 finishes")
	local total = Convoys.finalReward(base, 0.1) -- p1 (left), p2 and p4 all count
	local split = Contracts.convoySplit({ [2] = w2, [4] = w4, [0] = w1 }, total)
	check(
		e.money[2] == split[2] and e.money[4] == split[4],
		"the leaver's weight is not paid twice"
	)
	check(e.money[1] == nil, "the leaver is paid on rejoin, not now")
	local r = e.receiptFor(2)
	check(r and r.bonus > 0.09, "the team bonus counted the player who left")
	local hasLeft = false
	for _, row in r.rows do
		hasLeft = hasLeft or row.leftEarly
	end
	check(hasLeft, "the receipt shows the player who left")
	e.join(1)
	check(e.money[1] == owed and e.profiles[1].stats.convoyPending == nil, "paid on the next join")
end

-- flag off: exactly the old behaviour and nothing sent.
do
	local e = boot(false, { 1, 2, 3 })
	local snap = e.Convoy.snapshot(1)
	check(#snap.lines == 1, "one material")
	local base = snap.reward
	e.stockFraction(1, snap, 0.45)
	e.stockAll(2)
	e.Convoy.contribute(e.players[1])
	check(e.Convoy.snapshot(1).bonusNow == 0, "no team bonus")
	e.Convoy.contribute(e.players[2])
	check((e.money[1] or 0) + (e.money[2] or 0) == base, "paid the plain reward")
	check(#e.sent == 0, "no remote traffic with the flag off")
end
