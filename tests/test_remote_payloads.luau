-- Bad-payload cases at the remote handler itself (claude C10): the captured OnServerEvent callback is fired with
-- wrong types, NaN, huge numbers and giant strings. Nothing may change the profile, pay money or error.
local handlers: { [string]: any } = {}
local datas: { [any]: any } = {}
local dirty = 0
local paid = 0
local notes = 0
local function fakeRemotes()
	return {
		get = function(name: string)
			return {
				OnServerEvent = {
					Connect = function(_, fn)
						handlers[name] = fn
					end,
				},
				FireClient = function() end,
			}
		end,
	}
end
local stubs: { [string]: any } = {
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function()
			dirty += 1
		end,
	},
	Ledger = {
		source = function()
			paid += 1
			return true
		end,
	},
	NotifyService = {
		send = function()
			notes += 1
		end,
	},
	Remotes = fakeRemotes(),
	BadgeAwardService = { award = function() end, check = function() end },
	Players = {
		PlayerAdded = { Connect = function() end },
		GetPlayers = function()
			return {}
		end,
	},
}
local load = newServer(stubs, nil)

local function mkPlayer(id: number): any
	local attrs: { [string]: any } = {}
	return {
		UserId = id,
		Name = "P" .. id,
		Parent = {},
		SetAttribute = function(_, k: string, v: any)
			attrs[k] = v
		end,
		GetAttribute = function(_, k: string)
			return attrs[k]
		end,
		attrs = attrs,
	}
end

local nan = 0 / 0
local junk: { any } = {
	nan,
	math.huge,
	-math.huge,
	1e308,
	-1,
	0,
	true,
	{},
	{ "A" },
	function() end,
	string.rep("X", 100000),
	"\0\0\0",
	"",
	Vector3.new(1, 2, 3),
}

-- RedeemCode
do
	load("CodeService").start()
	check(handlers.RedeemCode ~= nil, "RedeemCode handler connected")
	local p = mkPlayer(301)
	datas[p] = { discoveries = {} }
	for i, bad in junk do
		local ok = pcall(handlers.RedeemCode, p, bad)
		check(ok, "RedeemCode survives junk payload #" .. i)
	end
	check(pcall(handlers.RedeemCode, p), "RedeemCode survives a missing payload")
	check(paid == 0, "junk redeems pay nothing")
	check(next(datas[p].discoveries) == nil, "junk redeems mark nothing used")
	-- a flood of junk from one player is throttled, a second player is unaffected
	for _ = 1, 300 do
		handlers.RedeemCode(p, "NOPE")
	end
	local q = mkPlayer(302)
	datas[q] = { discoveries = {} }
	local before = notes
	handlers.RedeemCode(q, "NOPE")
	check(notes == before + 1, "another player still gets an answer during someone else's flood")
end

-- PinGoal
do
	local ok, Objective = pcall(load, "ObjectiveService")
	check(ok, "ObjectiveService loads under stubs")
	if ok then
		Objective.start()
		check(handlers.PinGoal ~= nil, "PinGoal handler connected")
		local p = mkPlayer(303)
		datas[p] = { unlocks = {}, tutorial = { done = {} }, pinnedGoal = "keep_me" }
		for i, bad in junk do
			if bad ~= "" then
				local fine = pcall(handlers.PinGoal, p, bad)
				check(fine, "PinGoal survives junk payload #" .. i)
			end
		end
		check(datas[p].pinnedGoal == "keep_me", "junk pins do not change the saved goal")
		check(p.attrs.PinnedGoal == nil, "junk pins set no attribute")
	end
end
