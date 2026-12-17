--!strict
-- C111: pure text and state for the Yard Crew screen. Inputs are the Crew* player attributes the server publishes.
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
	return if type(v) == "number" and v == v and v >= 0 then v else 0
end

-- C145: "waiting for wages" line. nowSec is os.time() on the client; CrewNextAt is when the next wage tick is due.
local function waitLine(a: { [string]: any }, nowSec: number?): string
	if a.CrewWaiting ~= true or n(a.CrewCount) == 0 then
		return ""
	end
	local text = "Waiting for wages: $" .. comma(n(a.CrewWage)) .. " due"
	local nextAt = n(a.CrewNextAt)
	if nowSec and nextAt > 0 then
		local left = math.max(0, math.ceil(nextAt - nowSec))
		text ..= string.format(" in %d:%02d", left // 60, left % 60)
	end
	return text
end

function CrewHelper.view(a: { [string]: any }, money: number, nowSec: number?): View
	local crew, slots, fee = n(a.CrewCount), n(a.CrewSlots), n(a.CrewFee)
	local store, cap = n(a.CrewStore), n(a.CrewStoreCap)
	local hint = ""
	local can = false
	if slots == 0 then
		hint = "Crew open at tier 3."
	elseif crew >= slots then
		hint = "Crew full for this tier."
	elseif money < fee then
		hint = "Need $" .. comma(fee) .. " to hire."
	else
		can = true
	end
	return {
		canHire = can,
		hireText = if slots == 0 then "Locked" else "Hire - $" .. comma(fee),
		summary = crew .. " of " .. slots .. " crew",
		wageText = "Wages $" .. comma(n(a.CrewWage)) .. " per 10 min",
		storeText = "Stored scrap " .. comma(store) .. " / " .. comma(cap) .. " kg",
		storeRatio = if cap > 0 then math.clamp(store / cap, 0, 1) else 0,
		hint = hint,
		waitText = waitLine(a, nowSec),
	}
end

-- C150 (manager): one toast line for a paid wage tick. nil when nothing was paid or no crew.
function CrewHelper.paidText(crew: number, wage: number): string?
	if crew <= 0 or wage <= 0 then
		return nil
	end
	return "Crew paid $"
		.. comma(wage)
		.. " ("
		.. crew
		.. (if crew == 1 then " worker)" else " workers)")
end

return CrewHelper
