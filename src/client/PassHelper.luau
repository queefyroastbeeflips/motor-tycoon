--!strict
-- C112: pure rows and text for the Season pass screen. Inputs: SeasonPass config and the Pass* player attributes.
local Strings = require(script.Parent:WaitForChild("Strings"))
local PassHelper = {}

export type Cell = { state: string, text: string, bolts: number, coins: number }
export type Row = { level: number, free: Cell, premium: Cell }

local function comma(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

function PassHelper.claimed(list: string?): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(list) == "string" then
		for key in string.gmatch(list, "[^,]+") do
			out[key] = true
		end
	end
	return out
end

-- state is "claimed", "ready", "locked" (level not reached) or "premium" (needs the pass).
local function cell(
	P: any,
	level: number,
	reached: number,
	premium: boolean,
	owns: boolean,
	done: boolean,
	tier: number
): Cell
	local bolts: number = P.boltReward(level, premium)
	local coins: number = if premium then 0 else P.coinReward(level, tier)
	local parts = {}
	if coins > 0 then
		table.insert(parts, "$" .. comma(coins))
	end
	if bolts > 0 then
		table.insert(parts, Strings.fmt("PASS_BOLTS_FMT", bolts))
	end
	if level % 5 == 0 and #parts == 0 then
		table.insert(parts, Strings.t("PASS_KEEPSAKE"))
	end
	local state = if done
		then "claimed"
		elseif level > reached then "locked"
		elseif premium and not owns then "premium"
		else "ready"
	return {
		state = state,
		text = if #parts > 0 then table.concat(parts, " + ") else "-",
		bolts = bolts,
		coins = coins,
	}
end

function PassHelper.rows(P: any, xp: number, tier: number, owns: boolean, claims: string?): { Row }
	local reached: number = P.levelFor(xp)
	local done = PassHelper.claimed(claims)
	local out: { Row } = {}
	for level = 1, P.MAX_LEVEL do
		table.insert(out, {
			level = level,
			free = cell(P, level, reached, false, owns, done["f" .. level] == true, tier),
			premium = cell(P, level, reached, true, owns, done["p" .. level] == true, tier),
		})
	end
	return out
end

-- Progress to the next level, 0..1 (1 at max level).
function PassHelper.progress(P: any, xp: number): number
	if type(xp) ~= "number" or xp ~= xp or xp <= 0 then
		return 0
	end
	local safeXp = if xp == math.huge then P.xpToReach(P.MAX_LEVEL) else xp
	local level: number = P.levelFor(safeXp)
	if level >= P.MAX_LEVEL then
		return 1
	end
	local base: number = P.xpToReach(level)
	local nxt: number = P.xpToReach(level + 1)
	return math.clamp((safeXp - base) / math.max(1, nxt - base), 0, 1)
end

function PassHelper.countdown(now: number, endsAt: number): string
	local left = 0
	if
		type(now) == "number"
		and now == now
		and type(endsAt) == "number"
		and endsAt == endsAt
		and now < math.huge
		and endsAt < math.huge
	then
		left = math.max(0, math.floor(endsAt - now))
	end
	local d, h = math.floor(left / 86400), math.floor((left % 86400) / 3600)
	if d > 0 then
		return Strings.fmt("PASS_COUNTDOWN_DAYS_FMT", d, h)
	end
	return Strings.fmt("PASS_COUNTDOWN_HOURS_FMT", h, math.floor((left % 3600) / 60))
end

-- C131: text for the small "+N pass XP" toast. Gains within `gap` seconds merge; nil when nothing to show.
function PassHelper.toastText(gained: number): string?
	if gained ~= gained or gained <= 0 or gained == math.huge then
		return nil
	end
	return Strings.fmt("PASS_XP_GAIN_FMT", math.floor(gained))
end

-- C147: one line for rewards newly claimed between two PassClaims lists. nil when nothing new.
function PassHelper.claimToast(P: any, tier: number, before: string?, after: string?): string?
	local old = PassHelper.claimed(before)
	local found: { { level: number, premium: boolean } } = {}
	for key in PassHelper.claimed(after) do
		local kind, num = string.match(key, "^([fp])(%d+)$")
		local level = tonumber(num)
		if not old[key] and kind and level and level >= 1 and level <= P.MAX_LEVEL then
			table.insert(found, { level = level, premium = kind == "p" })
		end
	end
	if #found == 0 then
		return nil
	end
	if #found > 1 then
		return Strings.fmt("PASS_CLAIMED_MANY_FMT", #found)
	end
	local one = found[1]
	local c = cell(P, one.level, P.MAX_LEVEL, one.premium, true, true, tier)
	return Strings.fmt("PASS_CLAIMED_ONE_FMT", one.level, c.text)
end

return PassHelper
