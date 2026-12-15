--!strict
-- First-time tips (GAME_BIBLE 22.9, launch list 22.11): short tips that appear once each, the first time a moment
-- happens, then never again. Saved as discoveries["tip_<id>"]. At most one tip every GAP seconds and none in the
-- first QUIET seconds of a session, so they never pile up on top of the starter goals. The "Tips and hints" setting
-- turns them off. Pure: FirstTipService passes in which moments are happening now.
local FirstTips = {}

FirstTips.GAP = 45 -- seconds between two tips
FirstTips.QUIET = 60 -- seconds after joining before the first tip

export type Tip = { id: string, text: string }

-- In priority order: when two moments happen together, the first one shows.
FirstTips.LIST = {
	-- C70: first-10-minutes wins. Reported by EconomyService (sale) and WinchService (tow).
	{
		id = "firstSale",
		text = "First sale! Keep hauling: a full load pays 5% extra, and Contracts pay more.",
	},
	{
		id = "firstTow",
		text = "Nice rescue! Better cables from the shop pull heavier trucks and reel faster.",
	},
	{
		id = "rare",
		text = "A rare find! Rares sell high and fill the Codex. Have a look in the Codex.",
	},
	{
		id = "mud",
		text = "Mud slows trucks down. Better tyres from the Starter Garage get you through.",
	},
	{
		id = "fullTruck",
		text = "Bed nearly full. Sell it all at the Scrap Dealer: a full load pays 5% extra.",
	},
	{ id = "machine", text = "Machines side by side pass their output along. Layout matters." },
	{
		id = "night",
		text = "Night falls. Headlights switch on by themselves; press L (or Lights) to change them.",
	},
	{
		id = "contract",
		text = "Contracts pay more than the dealer for the same scrap. Try the Contract Board.",
	},
} :: { Tip }

function FirstTips.key(id: string): string
	return "tip_" .. id
end

-- The tip to show now, or nil. `happening` = which moments are true now; `seen` = discoveries;
-- `now` and `joinedAt` and `lastShown` are seconds (os.clock()).
function FirstTips.pick(
	happening: { [string]: boolean },
	seen: { [string]: any },
	now: number,
	joinedAt: number,
	lastShown: number?
): Tip?
	if now - joinedAt < FirstTips.QUIET then
		return nil
	end
	if lastShown and now - lastShown < FirstTips.GAP then
		return nil
	end
	for _, tip in FirstTips.LIST do
		if happening[tip.id] and not seen[FirstTips.key(tip.id)] then
			return tip
		end
	end
	return nil
end

return FirstTips
