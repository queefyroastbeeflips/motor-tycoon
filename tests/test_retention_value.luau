-- Retention value (claude C23): what a day of daily jobs is worth against the sim's coins per minute at each tier
-- (tools/balance_sim.py: T1 473, T2 420, T3 402, T4 298). Pins today's numbers so a Jobs change shows up here.
local load = newServer({}, nil)
local Jobs = load("Jobs")

local total, n = 0, 0
for _, job in Jobs.POOL do
	total += job.coins
	n += 1
end
local avg = total / n
check(n == 20, "pool has 20 jobs (update C23 doc if this changes): " .. n)
check(avg > 120 and avg < 140, "average base job pays about 129 coins: " .. avg)

local perMin = { [1] = 473, [2] = 420, [3] = 402, [4] = 298 }
local minutes: { [number]: number } = {}
for tier, rate in perMin do
	minutes[tier] = Jobs.COUNT * avg * Jobs.scale(tier) / rate
end
check(
	minutes[1] < 1.5,
	"T1: a full day of jobs is under 1.5 minutes of play, a weak hook: " .. minutes[1]
)
check(minutes[2] > 2 and minutes[2] < 4, "T2 jobs are about 3 minutes of play: " .. minutes[2])
check(minutes[3] > 6 and minutes[3] < 9, "T3 jobs are about 8 minutes of play: " .. minutes[3])
check(minutes[4] > 20 and minutes[4] < 30, "T4 jobs are about 26 minutes of play: " .. minutes[4])
check(
	minutes[1] < minutes[2] and minutes[2] < minutes[3] and minutes[3] < minutes[4],
	"job value rises with tier"
)
