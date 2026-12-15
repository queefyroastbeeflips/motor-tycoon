--!strict
-- Report and block rules (claude C20, docs/DESIGN/MODERATION.md). Pure data and functions; nothing is wired in yet.
-- Roblox already filters text and provides its own report and block tools; we only add game-specific limits.

local Moderation = {}

Moderation.REPORT_COOLDOWN = 30 -- seconds between any two reports from one player
Moderation.REPORTS_PER_HOUR = 5
Moderation.PER_TARGET_PER_DAY = 1 -- a player can report the same target once a day
Moderation.AUTO_HIDE_AT = 3 -- distinct reporters in a day that hide the target's trade/auction offers pending review
Moderation.MAX_REASON_LENGTH = 0 -- no free text: reasons are fixed ids, so nothing needs filtering
Moderation.REASONS = { "scam", "harassment", "griefing", "cheating", "other" } :: { string }
Moderation.BLOCK_LIST_MAX = 50

export type History = { times: { number }, byTarget: { [number]: number } }

function Moderation.validReason(reason: any): boolean
	if type(reason) ~= "string" then
		return false
	end
	return table.find(Moderation.REASONS, reason) ~= nil
end

-- Decide whether a report may be filed. Returns ok, reason-for-refusal. Does not mutate.
function Moderation.canReport(
	history: History,
	reporterId: number,
	targetId: any,
	reason: any,
	now: number
): (boolean, string?)
	if type(targetId) ~= "number" or targetId ~= targetId or targetId <= 0 or targetId % 1 ~= 0 then
		return false, "target"
	end
	if targetId == reporterId then
		return false, "self"
	end
	if not Moderation.validReason(reason) then
		return false, "reason"
	end
	local last = history.times[#history.times]
	if last and now - last < Moderation.REPORT_COOLDOWN then
		return false, "cooldown"
	end
	local hour = 0
	for _, t in history.times do
		if now - t < 3600 then
			hour += 1
		end
	end
	if hour >= Moderation.REPORTS_PER_HOUR then
		return false, "hourly"
	end
	local prev = history.byTarget[targetId]
	if prev and now - prev < 86400 then
		return false, "already"
	end
	return true
end

function Moderation.record(history: History, targetId: number, now: number)
	table.insert(history.times, now)
	history.byTarget[targetId] = now
end

-- True when enough distinct reporters flagged a target to hide their offers pending review. Reports are
-- { reporterId, time } entries; repeated reporters count once.
function Moderation.shouldHide(reports: { { number } }, now: number): boolean
	local seen: { [number]: boolean } = {}
	local n = 0
	for _, r in reports do
		if now - r[2] < 86400 and not seen[r[1]] then
			seen[r[1]] = true
			n += 1
		end
	end
	return n >= Moderation.AUTO_HIDE_AT
end

-- A block list is a set of UserIds; blocking is mutual for trade and visits (either side blocked = refused).
function Moderation.blocked(
	listA: { [number]: boolean },
	idA: number,
	listB: { [number]: boolean },
	idB: number
): boolean
	return listA[idB] == true or listB[idA] == true
end

return Moderation
