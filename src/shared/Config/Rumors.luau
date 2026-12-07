--!strict
-- One shopkeeper rumour per shop panel, picked by week number (docs/CONTENT/RUMORS.lua.md). Display only: no payout,
-- no state, nothing the server has to check.

local Rumors = {}

Rumors.LINES = {
	WestfieldMotors = {
		"Dealer says the Heavy Pickup likes mud less than it looks.",
		"A guy traded a tow truck for a barn. Never saw the barn.",
		"Nobody buys the flatbed first. Everybody wishes they had.",
		"I heard the old trucks hold their paint better. Don't ask me how.",
	},
	CountyTrailerSales = {
		"A trailer is only as good as the hitch behind it.",
		"Folks keep asking for a bigger one. Everything gets bigger eventually.",
		"Check your pin before the highway. Always check your pin.",
	},
	MillersHardware = {
		"The torch cuts faster than your patience. Buy one.",
		"Hand carts pay for themselves by lunch.",
		"That metal detector only works if you stop talking.",
		"Somebody dug a hole by the old pond. Never found out what for.",
	},
	IronworksEquipment = {
		"Presses like company. Put them next to something.",
		"Steel loves being squeezed. Copper loves being paid more.",
		"A good layout beats a good machine.",
		"The conveyor doesn't care how fast you are, only how organised.",
	},
} :: { [string]: { string } }

-- The rumour for a shop this week, or nil when the shop has none.
function Rumors.forShop(shopId: string, now: number): string?
	local lines = Rumors.LINES[shopId]
	if not lines or #lines == 0 then
		return nil
	end
	local week = math.floor(now / 604800)
	return lines[week % #lines + 1]
end

return Rumors
