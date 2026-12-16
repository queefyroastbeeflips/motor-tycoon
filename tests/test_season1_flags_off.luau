-- C134: with every Season 1 flag off, the pass and crew services change nothing and pay nothing.
local data: any =
	{ stats = { passXp = 100000, crew = 1 }, discoveries = {}, unlocks = {}, money = 5 }
local paid, bolts, attrs = 0, 0, 0
local load = newServer({
	Flags = {
		enabled = function()
			return false
		end,
	},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, _, amount)
			paid += amount
			return true
		end,
		spend = function()
			paid += 1
			return true
		end,
	},
	Bolts = {
		add = function(_, n)
			bolts += n
		end,
	},
	NotifyService = { send = function() end },
	Remotes = {
		get = function()
			return { OnServerEvent = { Connect = function() end } }
		end,
	},
}, nil)
local p: any = {
	UserId = 1,
	SetAttribute = function()
		attrs += 1
	end,
}
local Pass: any = load("SeasonPassService")
local Crew: any = load("YardCrewService")

local ok, why = Pass.claim(p, 1, "free")
check(ok == false and why == "off", "pass claim refused while off")
check(Pass.addXp(p, "contract") == 0, "no pass xp while off")
Pass.publish(p)
check(attrs == 0, "pass publishes no attributes while off")
local hok, hwhy = Crew.hire(p)
check(hok == false and hwhy == "off", "crew hire refused while off")
check(Crew.tick(p, 1e9) == 0, "crew tick pays nothing while off")
check(paid == 0 and bolts == 0, "no cash or bolts moved")
check(
	data.stats.passXp == 100000 and data.stats.crew == 1 and data.money == 5,
	"saved data untouched"
)
