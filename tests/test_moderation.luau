-- Moderation rules (claude C20): report validation, limits, auto-hide, mutual block.
local load = newServer({}, nil)
local M = load("Moderation")

local function hist(): any
	return { times = {}, byTarget = {} }
end

local h = hist()
local ok, why = M.canReport(h, 1, 2, "scam", 1000)
check(ok == true, "a valid first report is allowed")
M.record(h, 2, 1000)
ok, why = M.canReport(h, 1, 3, "scam", 1010)
check(ok == false and why == "cooldown", "second report inside the cooldown refused")
ok, why = M.canReport(h, 1, 2, "scam", 1100)
check(ok == false and why == "already", "same target twice in a day refused")
ok = M.canReport(h, 1, 2, "scam", 1000 + 86400)
check(ok == true, "same target again after a day is allowed")

for _, junk in { 0, -3, 1.5, 0 / 0, "2", {}, true } do
	check(
		select(1, M.canReport(hist(), 1, junk, "scam", 1)) == false,
		"junk target refused: " .. tostring(junk)
	)
end
check(select(2, M.canReport(hist(), 7, 7, "scam", 1)) == "self", "cannot report yourself")
for _, junk in { "free text", "", 5, {}, false } do
	check(M.validReason(junk) == false, "junk reason refused")
end
for _, r in M.REASONS do
	check(M.validReason(r), "reason accepted: " .. r)
end

local flood = hist()
local t = 0
local allowed = 0
for target = 10, 40 do
	t += M.REPORT_COOLDOWN
	if M.canReport(flood, 1, target, "other", t) then
		M.record(flood, target, t)
		allowed += 1
	end
end
check(allowed == M.REPORTS_PER_HOUR, "hourly cap holds against a flood: " .. allowed)

local reports = { { 1, 100 }, { 1, 110 }, { 2, 120 } }
check(M.shouldHide(reports, 200) == false, "one reporter twice plus another is not enough")
table.insert(reports, { 3, 130 })
check(M.shouldHide(reports, 200) == true, "three distinct reporters hide the offers")
check(
	M.shouldHide(reports, 100 + 86400 + 1) == false
		or M.shouldHide(reports, 100 + 86400 + 1) == false,
	"old reports expire"
)

check(M.blocked({ [2] = true }, 1, {}, 2) == true, "A blocked B refuses")
check(M.blocked({}, 1, { [1] = true }, 2) == true, "B blocked A refuses too")
check(M.blocked({}, 1, {}, 2) == false, "no blocks allows")
