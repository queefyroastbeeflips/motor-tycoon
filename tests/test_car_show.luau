-- C96 Car Show ranking, including ties.
local load = newServer({}, nil)
local C = load("CarShow")
check(C.score(3, 2) == 40, "score")
check(C.score(-1, 0 / 0) == 0, "bad counts score zero")
local list = {
	{ name = "a", userId = 5, score = 30 },
	{ name = "b", userId = 2, score = 30 },
	{ name = "c", userId = 9, score = 50 },
	{ name = "d", userId = 1, score = 10 },
	{ name = "e", userId = 3, score = 20 },
	{ name = "f", userId = 4, score = 5 },
}
local top = C.top(list)
check(#top == 5, "top five only")
check(top[1].name == "c", "highest first")
check(top[2].name == "b" and top[3].name == "a", "tie goes to the lower userId")
check(top[5].name == "d", "fifth place")
check(list[1].name == "a", "input not reordered")
check(#C.top({}) == 0, "empty list")
