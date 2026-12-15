-- C68 weekly rescue board: flag gate, clamp, weekly reset, ordering. Uses the real WeeklyRescueService.
local load = newServer({}, {
	ReplicatedStorage = setmetatable({
		SetAttribute = function() end,
	}, {
		__index = function(_, key)
			if key == "Shared" or key == "Config" then
				return setmetatable({}, {
					__index = function(_, name)
						if name == "Config" then
							return setmetatable({}, {
								__index = function(_, n)
									return n
								end,
							})
						end
						return name
					end,
				})
			end
			return key
		end,
	}),
})
local Flags = load("Flags")
local S = load("WeeklyRescueService")
local R = load("WeeklyRescue")
local function who(id: number, name: string): any
	return { UserId = id, Name = name }
end
local a, b = who(1, "Ann"), who(2, "Bob")
local t0 = 1000 * R.WEEK_SECONDS

Flags.set("weeklyRescue", false)
S.note(a, 1, t0)
check(S.countOf(a) == 0, "flag off counts nothing")

Flags.set("weeklyRescue", true)
S.note(a, 1, t0)
S.note(a, -5, t0)
S.note(a, 0 / 0, t0)
check(S.countOf(a) == 1, "junk and negative count nothing")
S.note(b, 10 ^ 9, t0)
check(S.countOf(b) == R.MAX_PER_CALL, "one report is clamped")
S.note(a, 1, t0 + 3600)
check(S.countOf(a) == 2, "same week adds up")
S.note(a, 1, t0 + R.WEEK_SECONDS)
check(S.countOf(a) == 1 and S.countOf(b) == 0, "a new week resets the board")

local rows = {
	{ userId = 3, name = "C", rescues = 5 },
	{ userId = 2, name = "B", rescues = 9 },
	{ userId = 1, name = "A", rescues = 9 },
}
local top = R.top(rows, 2)
check(
	#top == 2 and top[1].userId == 1 and top[2].userId == 2,
	"ties go to the lower userId, cut to n"
)
check(R.encode(rows) == "A:9|B:9|C:5", "board string is ordered")
Flags.set("weeklyRescue", false)
