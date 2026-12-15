-- C58 weekly haul board: flag gate, clamp, weekly reset, ordering. Uses the real WeeklyHaulService.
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
local S = load("WeeklyHaulService")
local H = load("WeeklyHaul")
local function who(id: number, name: string): any
	return { UserId = id, Name = name }
end
local a, b = who(1, "Ann"), who(2, "Bob")
local t0 = 1000 * H.WEEK_SECONDS

Flags.set("weeklyHaul", false)
S.note(a, 50, t0)
check(S.kgOf(a) == 0, "flag off counts nothing")

Flags.set("weeklyHaul", true)
S.note(a, 50, t0)
S.note(a, -5, t0)
S.note(a, 0 / 0, t0)
check(S.kgOf(a) == 50, "junk and negative kg count nothing")
S.note(b, 10 ^ 9, t0)
check(S.kgOf(b) == H.MAX_PER_SALE, "one sale is clamped")
S.note(a, 20, t0 + 3600)
check(S.kgOf(a) == 70, "same week adds up")
S.note(a, 5, t0 + H.WEEK_SECONDS)
check(S.kgOf(a) == 5 and S.kgOf(b) == 0, "a new week resets the board")

local top = H.top({
	{ userId = 3, name = "C", kg = 5 },
	{ userId = 2, name = "B", kg = 9 },
	{ userId = 1, name = "A", kg = 9 },
}, 2)
check(
	#top == 2 and top[1].userId == 1 and top[2].userId == 2,
	"ties go to the lower userId, cut to n"
)
check(H.week(t0) == 1000 and H.clampKg(2.9) == 2, "week index and floor")
Flags.set("weeklyHaul", false)
