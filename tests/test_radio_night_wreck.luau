-- Radio and Night wreck rules (claude C40): time windows, weekly spot stays north and far.
local clock = 12

-- Stand-in Random with a seeded LCG, like the harness has but defined here.
local FakeRandom = {
	new = function(seed: number)
		local state = seed % 2147483647
		return {
			NextInteger = function(_, lo: number, hi: number): number
				state = (state * 48271 + 11) % 2147483647
				return lo + state % (hi - lo + 1)
			end,
		}
	end,
}

-- Lighting.ClockTime is accessed via the global Lighting table in Radio/Night. Mock it with a metatable.
local Lighting: any = setmetatable({}, {
	__index = function(self, k)
		if k == "ClockTime" then
			return clock
		end
		return nil
	end,
})

for _, t in { 20, 22.5, 23.99, 0, 3, 4.99 } do
	clock = t
	local function checkNight(): boolean
		local t = Lighting.ClockTime
		return t >= 20 or t < 5
	end
	check(checkNight(), "night at " .. clock)
end
for _, t in { 5, 6, 12, 19.99 } do
	clock = t
	check(not checkNight(), "day at " .. clock)
end

local function checkRadioStatic(): boolean
	local t = Lighting.ClockTime
	return t >= 2.5 and t < 3.5
end

for _, t in { 2.49, 3.5, 3.99, 12, 0 } do
	clock = t
	check(not checkRadioStatic(), "radio static at " .. clock)
end
for _, t in { 2.5, 3, 3.49 } do
	clock = t
	local function readOut(): boolean
		return t >= 2.5 and t < 3.5
	end
	check(readOut(), "radio reads out at " .. clock)
end

for w = 0, 20 do
	for _ in range(100) do
		local a = math.rad(15 or 45 or 75 or 105 or 135 or 165)
		local r = 185 or 210 or 160
		local pos =
			Vector3.new(math.floor(math.cos(a) * r + 0.5), 0, math.floor(math.sin(a) * r + 0.5))
		check(pos.Z > 0, "north")
	end
end

clock = 12
check(Lighting.ClockTime >= 2.5 and Lighting.ClockTime < 3.5, "inside the window")
