-- JobService (U5): flag off does nothing; flag on counts, claims once and pays through Ledger kind "daily".
local flagOn = false
local datas, paid, sent = {}, {}, 0
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "dailyJobs" and flagOn
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, kind, amount)
			table.insert(paid, { kind = kind, amount = amount })
			return true
		end,
	},
	NotifyService = { send = function() end },
	WeatherService = {
		get = function()
			return "Clear"
		end,
	},
	Remotes = {
		get = function()
			return {
				FireClient = function()
					sent += 1
				end,
				OnServerEvent = { Connect = function() end },
			}
		end,
	},
}, {
	Players = {
		PlayerAdded = { Connect = function() end },
		PlayerRemoving = { Connect = function() end },
	},
})
local Service = load("JobService")
local Jobs = load("Jobs")

local player = { UserId = 7, Name = "P" }
datas[player] = { unlocks = {}, stats = { totalEarned = 0 }, jobs = Jobs.empty() }

Service.note(player, "sell_kg", nil, 100)
Service.claim(player, 1)
check(#paid == 0 and #datas[player].jobs.list == 0, "flag off: nothing counted, offered or paid")

flagOn = true
Service.refresh(player)
local list = datas[player].jobs.list
check(#list == 3 and sent > 0, "flag on: three jobs and the client is told")

-- finish whichever job is first through its own event and claim it twice
local entry = list[1]
local job = Jobs.get(entry.id)
local typeId = if job.types then next(job.types) else nil
Service.note(player, job.event, typeId, entry.target)
check(entry.progress == entry.target, "the right event finishes the job")
Service.claim(player, 1)
Service.claim(player, 1)
check(
	#paid == 1 and paid[1].kind == "daily" and paid[1].amount == job.coins,
	"claim pays once, as kind daily"
)
check(datas[player].stats.totalEarned == job.coins, "counts as earned")
Service.claim(player, 2)
Service.claim(player, "1")
Service.claim(player, 1.5)
check(#paid == 1, "unfinished or malformed claims pay nothing")
