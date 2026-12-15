-- Config tables must agree with each other, and processing must not become a money printer.
local load = newServer({}, nil)
local Materials, Machines, Shops, Contracts =
	load("Materials"), load("Machines"), load("Shops"), load("Contracts")

for id, m in Materials do
	check(m.id == id, "material id " .. id)
	check(
		m.processedInto == nil or Materials[m.processedInto],
		id .. " processes into a real material"
	)
end
for id, machine in Machines do
	check(machine.id == id and machine.price > 0, "machine " .. id)
	for _, r in machine.recipes do
		local input, output = Materials[r.input], Materials[r.output]
		check(input and output, id .. " recipe materials exist")
		check(r.inputQty >= 1 and r.outputQty >= 1 and r.seconds > 0, id .. " recipe numbers")
		local ratio = output.rawValue * r.outputQty / (input.rawValue * r.inputQty)
		check(ratio >= 1 and ratio <= 1.35, id .. " premium out of range: " .. ratio)
	end
end
for shopId, shop in Shops do
	for _, item in shop.items do
		check(item.price > 0, shopId .. " price")
		if item.kind == "Machine" then
			check(Machines[item.itemId], shopId .. " sells a real machine " .. item.itemId)
		end
	end
end
for _, materialId in Contracts.CONVOY_POOL do
	check(Materials[materialId], "convoy material " .. materialId)
end

-- A convoy payout never creates or loses a dollar.
for trial = 1, 3000 do
	local weights = {}
	for i = 1, math.random(1, 8) do
		weights[i] = math.random(1, 900)
	end
	local total, paid = math.random(1, 5000), 0
	for _, share in Contracts.convoySplit(weights, total) do
		check(share >= 0, "no negative share")
		paid += share
	end
	check(paid == total, "split adds up")
end

-- Save migration: old records load with their progress intact, gain every newer field once, and round-trip stably.
do
	local function deepCopy(v: any): any
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = deepCopy(x)
		end
		return out
	end

	local records: { [string]: any } = {}
	local fail = false
	local store = {
		UpdateAsync = function(_, k, f)
			if fail then
				error("store down")
			end
			local result = f(deepCopy(records[k]))
			if result then
				records[k] = deepCopy(result)
			end
			return result
		end,
	}
	local loadData = newServer({}, {
		DataStoreService = {
			GetDataStore = function()
				return store
			end,
		},
		RunService = {
			IsStudio = function()
				return false
			end,
		},
	})
	local DataService, Types = loadData("DataService"), loadData("Types")
	local function player(id: number): any
		return {
			UserId = id,
			Name = "p" .. id,
			IsDescendantOf = function()
				return true
			end,
			Kick = function() end,
		}
	end

	-- A v1 record: only money, goods and one unlock.
	records.Player_1 = {
		data = {
			schemaVersion = 1,
			money = 250,
			inventory = { SteelSheet = 4 },
			unlocks = { tier_1 = true },
		},
		lockTime = 0,
	}
	local s1 = DataService._loadProfile(player(1))
	check(s1 ~= nil and s1.data.money == 250, "v1 record keeps its money")
	check(
		s1.data.inventory.SteelSheet == 4 and s1.data.unlocks.tier_1 == true,
		"v1 keeps goods and unlocks"
	)
	check(s1.data.schemaVersion == Types.SCHEMA_VERSION, "v1 is stamped with the current schema")
	local defaults = Types.defaultPlayerData()
	for k in defaults do
		check(s1.data[k] ~= nil, "v1 gained field " .. k)
	end
	check(s1.data.permissions.allow ~= nil and s1.data.plot.pieces ~= nil, "v6/v7 fields exist")

	-- v3 machines: no uid, one already has one. New uids never collide with it.
	records.Player_2 = {
		data = {
			schemaVersion = 3,
			money = 0,
			plot = { placed = { { id = "a" }, { id = "b", uid = 7 }, { id = "c" } } },
		},
		lockTime = 0,
	}
	local s2 = DataService._loadProfile(player(2))
	local seen, ok = {}, true
	for _, m in s2.data.plot.placed do
		if m.uid == nil or seen[m.uid] then
			ok = false
		end
		seen[m.uid] = true
	end
	check(ok, "every machine has a unique uid")
	check(s2.data.plot.placed[2].uid == 7, "an existing uid is kept")
	check(s2.data.money == 0, "zero money is not replaced by the default")

	-- Round trip: save, load again, nothing changes and nothing doubles.
	s2.data.money = 999
	check(DataService._saveProfile(player(2), s2, true), "release save ok")
	check(records.Player_2.lockJobId == nil, "lock released")
	local s2b = DataService._loadProfile(player(2))
	check(s2b.data.money == 999 and #s2b.data.plot.placed == 3, "round trip keeps progress")
	check(s2b.data.plot.placed[1].uid == s2.data.plot.placed[1].uid, "uids are stable across loads")
	local again = DataService.migrate(deepCopy(s2b.data))
	check(
		again.money == 999 and again.schemaVersion == Types.SCHEMA_VERSION,
		"migrating twice changes nothing"
	)

	-- A brand new player gets the defaults and a record; an unreadable store hands out nothing.
	local s3 = DataService._loadProfile(player(3))
	check(
		s3 ~= nil and s3.data.money == 100 and records.Player_3 ~= nil,
		"new player gets defaults"
	)
	fail = true
	check(
		DataService._loadProfile(player(4)) == nil and records.Player_4 == nil,
		"failed read never hands out defaults"
	)
end
