-- Sprint: stamina is the server's, spamming gains nothing, and carrying never saves a sprint speed.
local flag = true
local carried = false
local limited = false
local load = newServer({
	Flags = {
		enabled = function()
			return flag
		end,
	},
	RateLimit = {
		allow = function()
			return not limited
		end,
	},
	BundleService = {
		carried = function()
			return carried
		end,
	},
	Remotes = {},
}, nil)
local Movement, Stride, Sprint = load("Movement"), load("Stride"), load("SprintService")

local attributes = {}
local humanoid = {
	WalkSpeed = 16,
	Health = 100,
	GetAttribute = function(_, k)
		return attributes[k]
	end,
	SetAttribute = function(_, k, v)
		attributes[k] = v
	end,
}
local root = { AssemblyLinearVelocity = { X = 16, Y = 0, Z = 0 } }
local mine = {}
local player = {
	Character = {
		FindFirstChildOfClass = function()
			return humanoid
		end,
		FindFirstChild = function()
			return root
		end,
	},
	GetAttribute = function(_, k)
		return mine[k]
	end,
	SetAttribute = function(_, k, v)
		mine[k] = v
	end,
}
local function run(seconds)
	for _ = 1, math.floor(seconds * 10 + 0.5) do
		Sprint.step(player, 0.1)
	end
end
local fast = 16 * Movement.SPRINT_MULT
local function near(a, b)
	return math.abs(a - b) < 1e-6
end

run(1)
check(humanoid.WalkSpeed == 16, "walking until asked")
for _ = 1, 50 do
	Sprint.want(player, true)
end
Sprint.step(player, 0.1)
check(near(humanoid.WalkSpeed, fast), "pressing fifty times is one sprint speed")
Sprint.want(player, "yes")
Sprint.step(player, 0.1)
check(humanoid.WalkSpeed == 16, "anything but true means released")

Sprint.want(player, true)
run(7)
check(humanoid.WalkSpeed == 16 and mine.Stamina < Movement.RESTART_AT + 30, "runs dry")
attributes = {}
Sprint.want(player, false)
run(20)
check(mine.Stamina == Movement.STAMINA, "refills fully and stops there")

root.AssemblyLinearVelocity = { X = 0, Y = 0, Z = 0 }
Sprint.want(player, true)
run(3)
check(mine.Stamina == Movement.STAMINA, "standing still costs nothing")
root.AssemblyLinearVelocity = { X = 16, Y = 0, Z = 0 }

for _, block in { "seat", "crate", "part", "flag" } do
	Sprint.step(player, 0.1)
	check(near(humanoid.WalkSpeed, fast), "sprinting before " .. block)
	humanoid.SeatPart = if block == "seat" then {} else nil
	carried = block == "crate"
	mine.CarryingPart = if block == "part" then 3 else nil
	flag = block ~= "flag"
	Sprint.step(player, 0.1)
	check(humanoid.WalkSpeed == 16, "no sprint: " .. block)
	humanoid.SeatPart, carried, mine.CarryingPart, flag = nil, false, nil, true
end

-- A crate picked up mid-sprint: the carry code stops the sprint first, then saves the true walk speed.
Sprint.step(player, 0.1)
Stride.stop(humanoid)
local saved = humanoid.WalkSpeed
humanoid.WalkSpeed, carried = saved * 0.6, true
Sprint.step(player, 0.1)
check(saved == 16 and near(humanoid.WalkSpeed, 9.6), "carry speed is left alone")

Sprint.want(player, false)
limited = true
carried, humanoid.WalkSpeed = false, 16
Sprint.want(player, true)
Sprint.step(player, 0.1)
check(humanoid.WalkSpeed == 16, "a rate limited press does nothing")
