--!strict
-- C111: pure text and state for the Yard Crew screen. Inputs are the Crew* player attributes the server publishes.
local Strings = require(script.Parent:WaitForChild("Strings"))
local CrewHelper = {}

export type View = {
	canHire: boolean,
	hireText: string,
	summary: string,
	wageText: string,
	storeText: string,
	storeRatio: number,
	hint: string,
	waitText: string,
}

local function comma(n: number): string
	local text = tostring(math.floor(n))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return text
end

local function n(v: any): number
	return if type(v) == "number" and v == v and v >= 0 and v < math.huge then v else 0
end

-- C145: "waiting for wages" line. nowSec is os.time() on the client; CrewNextAt is when the next wage tick is due.
local function waitLine(a: { [string]: any }, nowSec: number?): string
	if a.CrewWaiting ~= true or n(a.CrewCount) == 0 then
		return ""
	end
	local wageText = comma(n(a.CrewWage))
	local nextAt = n(a.CrewNextAt)
	local safeNow = if type(nowSec) == "number" and nowSec == nowSec then nowSec else nil
	if safeNow and nextAt > 0 then
		local left = math.max(0, math.ceil(nextAt - safeNow))
		return Strings.fmt("CREW_WAIT_IN_FMT", wageText, left // 60, left % 60)
	end
	return Strings.fmt("CREW_WAIT_DUE_FMT", wageText)
end

function CrewHelper.view(a: { [string]: any }, money: number, nowSec: number?): View
	local crew, slots, fee = n(a.CrewCount), n(a.CrewSlots), n(a.CrewFee)
	local store, cap = n(a.CrewStore), n(a.CrewStoreCap)
	local safeMoney = n(money)
	local hint = ""
	local can = false
	if slots == 0 then
		hint = Strings.t("CREW_NEED_TIER3")
	elseif crew >= slots then
		hint = Strings.t("CREW_TIER_FULL")
	elseif safeMoney < fee then
		hint = Strings.fmt("CREW_NEED_CASH_FMT", comma(fee))
	else
		can = true
	end
	return {
		canHire = can,
		hireText = if slots == 0
			then Strings.t("CREW_LOCKED_BTN")
			else Strings.fmt("CREW_HIRE_FMT", comma(fee)),
		summary = Strings.fmt("CREW_SUMMARY_FMT", crew, slots),
		wageText = Strings.fmt("CREW_WAGES_FMT", comma(n(a.CrewWage))),
		storeText = Strings.fmt("CREW_STORED_FMT", comma(store), comma(cap)),
		storeRatio = if cap > 0 then math.clamp(store / cap, 0, 1) else 0,
		hint = hint,
		waitText = waitLine(a, nowSec),
	}
end

-- C150 (manager): one toast line for a paid wage tick. nil when nothing was paid or no crew.
function CrewHelper.paidText(crew: number, wage: number): string?
	if
		type(crew) ~= "number"
		or type(wage) ~= "number"
		or crew ~= crew
		or wage ~= wage
		or crew <= 0
		or wage <= 0
		or crew == math.huge
		or wage == math.huge
	then
		return nil
	end
	if crew == 1 then
		return Strings.fmt("CREW_PAID_SINGULAR_FMT", comma(wage), crew)
	end
	return Strings.fmt("CREW_PAID_PLURAL_FMT", comma(wage), crew)
end

return CrewHelper
