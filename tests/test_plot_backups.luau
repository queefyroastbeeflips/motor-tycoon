-- P-1 rolling plot backups: keeps 3, spaced apart, always snapshots before a wipe, never throws on odd data.
local load = newServer({})
local B = load("PlotBackups")
local function plot(n: number)
	local pieces = {}
	for i = 1, n do
		pieces[i] = i
	end
	return { placed = {}, pieces = pieces, pieceParts = {} }
end
local function rec(p: any, backups: any)
	return { data = { plot = p }, plotBackups = backups }
end

check(#B.take(nil, plot(3), 100) == 0, "no stored record, no backup")
check(#B.take(rec(plot(0), nil), plot(3), 100) == 0, "an empty stored plot is not worth a backup")
local b = B.take(rec(plot(5), nil), plot(6), 100)
check(#b == 1 and #b[1].plot.pieces == 5, "first save keeps the stored plot")
check(#B.take(rec(plot(6), b), plot(7), 150) == 1, "too soon: no second backup")
local b2 = B.take(rec(plot(6), b), plot(7), 100 + B.MIN_GAP)
check(#b2 == 2 and #b2[2].plot.pieces == 6, "after the gap a new backup is added")
check(
	#B.take(rec(plot(5), b), plot(9), 100 + B.MIN_GAP) == 1,
	"identical to the newest backup: not added again"
)
local b3 = B.take(rec(plot(7), b2), plot(0), 800)
check(#b3 == 3 and #b3[3].plot.pieces == 7, "a wipe snapshots at once, ignoring the gap")
local b4 = B.take(rec(plot(8), b3), plot(0), 810)
check(#b4 == 3 and #b4[3].plot.pieces == 8 and #b4[1].plot.pieces == 6, "keeps only the newest 3")
local snap = B.newest({ plotBackups = b4 })
check(snap ~= nil and #snap.plot.pieces == 8, "newest picks the latest")
check(B.newest({}) == nil, "no backups, nothing newest")
local copyCheck = rec(plot(4), nil)
local c = B.take(copyCheck, plot(0), 5)
copyCheck.data.plot.pieces[1] = 99
check(c[1].plot.pieces[1] == 1, "snapshot is a copy, later edits do not change it")
check(
	#B.take({ data = "junk", plotBackups = { 5, { t = "x" } } }, plot(1), 1) == 0,
	"odd stored data is ignored"
)
check(B.size(plot(3)) == 3 and B.size(nil) == 0, "size counts pieces")
