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

-- C105 polish
local load2 = newServer({}, nil)
local CS = load2("CarShow")
check(
	CS.score(1000, 0) == CS.MAX_PAINTS * CS.PER_PAINT
		and CS.score(0, 1000) == CS.MAX_ITEMS * CS.PER_ITEM,
	"score caps"
)
check(
	CS.eligible(1) and not CS.eligible(0) and not CS.eligible(0 / 0),
	"fresh accounts not on the board"
)
local SR = load2("ScrapRush")
local start = SR.lastStart(1800000000)
check(
	SR.isWarning(SR.nextStart(start) - 300) and not SR.isWarning(SR.nextStart(start) - 700),
	"warning window"
)
check(not SR.isWarning(start + 10), "no warning during a rush")
check(
	SR.stripCounts(nil, 100) and not SR.stripCounts(100, 101) and SR.stripCounts(100, 103),
	"strip gap"
)

-- C154: paint count and board text
local colors = {
	{ name = "a" },
	{ name = "b", requiresDiscovery = "x" },
	{ name = "c", requiresEntries = 10 },
}
check(C.paintCount(colors, {}, 0) == 1, "only free color")
check(C.paintCount(colors, { x = true }, 10) == 3, "all unlocked")
check(C.boardLines({})[1] == "No garages ranked yet", "empty board")
check(
	C.boardLines({ { name = "Ann", userId = 1, score = 120 } })[1] == "1. Ann - 120",
	"board line"
)

-- G217: CarShowBoard & EventResult 1.4x wrapping, UITextSizeConstraint, CurrentCamera disconnect, and zero raw RGB
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if typeof(CLIENT_SOURCES) == "table" then
	for _, boardName in { "CarShowBoard.client.luau", "EventResult.client.luau" } do
		local bsrc = CLIENT_SOURCES[boardName] or ""
		check(
			#bsrc > 0
				and string.find(bsrc, "Color3.fromRGB", 1, true) == nil
				and string.find(bsrc, "UITextSizeConstraint", 1, true) ~= nil
				and string.find(bsrc, "TextTruncate.AtEnd", 1, true) ~= nil
				and string.find(bsrc, "sizeConn:Disconnect()", 1, true) ~= nil,
			"G217: "
				.. boardName
				.. " enforces UITextSizeConstraint, AtEnd truncation, camera disconnect, and zero raw RGB"
		)
	end
end
