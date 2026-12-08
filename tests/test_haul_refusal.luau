-- A refused salvage haul names the real cause: no truck, truck too small, truck too full, or truck too far.
local load = newServer({})
local Refusal = load("HaulRefusal")
local function has(text, part)
	return string.find(text, part, 1, true) ~= nil
end

check(has(Refusal.message(400, 100, nil), "Starter Garage"), "no truck, big haul")
check(has(Refusal.message(40, 60, nil), "Sell first"), "no truck, small haul")

local near = { near = true, free = 600, capacity = 600 }
local text = Refusal.message(840, 100, near)
check(has(text, "840") and has(text, "600") and has(text, "bigger"), "bigger than the truck")
check(not has(text, "within range"), "a near truck is not called far")

text = Refusal.message(400, 100, { near = true, free = 250, capacity = 600 })
check(has(text, "400") and has(text, "250") and has(text, "unload"), "truck too full")

text = Refusal.message(400, 100, { near = false, free = 600, capacity = 600 })
check(has(text, "within range"), "far truck with room")
text = Refusal.message(40, 60, { near = false, free = 600, capacity = 600 })
check(has(text, "closer"), "far truck, haul that hands could hold")

text = Refusal.message(300, 100, { near = true, free = -20, capacity = 600 })
check(has(text, "room for 0."), "overfull truck never shows negative room")
