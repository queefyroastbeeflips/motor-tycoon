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

-- Quest service, same rule: flag off means no accept, no progress, no attributes, no save change.
local Quest: any = load("QuestService")
local qdata = data.stats
local qok, qwhy = Quest.accept(p, "anything", "anyone")
check(qok == false and qwhy == "off", "quest accept refused while off")
check(Quest.note(p, "haul", "x", 5) == 0, "quest note advances nothing while off")
Quest.publish(p)
check(attrs == 0, "quest publishes no attributes while off")
check(
	data.stats == qdata and data.stats.passXp == 100000 and data.stats.crew == 1,
	"quest left saved stats alone"
)
check(paid == 0 and bolts == 0, "quest moved no cash or bolts")

-- Legacy stars and the legend contract, same rule.
local Legacy: any = load("LegacyService")
local Legend: any = load("LegendContractService")
data.stats.totalEarned = 1e12
check(Legacy.refresh(p) == 0 and attrs == 0, "legacy stars not published while off")
check(Legend.step(p, 1) == false, "legend contract counts no step while off (no active contract)")
check(paid == 0 and bolts == 0, "legacy and legend moved no cash or bolts")

-- Dustbowl storm: off means it never touches ReplicatedStorage (the harness stub has no SetAttribute, so a
-- call that got past the flag would error here).
local Dust: any = load("DustbowlService")
local dok = pcall(Dust.refresh, 1e6)
check(dok, "dustbowl refresh is a no-op while off")
