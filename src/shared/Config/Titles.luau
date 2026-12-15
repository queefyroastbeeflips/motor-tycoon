--!strict
-- Titles a player can wear over their head. Earned titles are DERIVED from saved stats and discoveries (nothing to
-- keep in sync); only the chosen one is saved, as unlocks["title_sel_<id>"] (at most one). Numbers are test values.

export type Source = {
	stats: { [string]: any },
	discoveries: { [string]: any },
	unlocks: { [string]: boolean },
}

export type Title = {
	id: string,
	name: string,
	how: string, -- shown in the panel while locked
	earned: (Source) -> boolean,
}

local function num(v: any): number
	return if typeof(v) == "number" then v else 0
end

local function codexEntries(s: Source): number
	local n = 0
	for key, v in s.discoveries do
		if v and string.sub(key, 1, 6) == "codex_" and string.sub(key, 1, 12) ~= "codex_milest" then
			n += 1
		end
	end
	return n
end

local Titles = {}

Titles.codexEntries = codexEntries

Titles.LIST = {
	{
		id = "scrapper",
		name = "Scrapper",
		how = "Everyone starts here.",
		earned = function(_s: Source): boolean
			return true
		end,
	},
	{
		id = "wrecker",
		name = "Wrecker",
		how = "Strip 100 wrecks.",
		earned = function(s: Source): boolean
			return num(s.stats.salvageDismantled) >= 100
		end,
	},
	{
		id = "demolisher",
		name = "Demolisher",
		how = "Strip 1,000 wrecks.",
		earned = function(s: Source): boolean
			return num(s.stats.salvageDismantled) >= 1000
		end,
	},
	{
		id = "contractor",
		name = "Contractor",
		how = "Finish 10 contracts.",
		earned = function(s: Source): boolean
			return num(s.stats.contractsDone) >= 10
		end,
	},
	{
		id = "tycoon",
		name = "Tycoon",
		how = "Earn $25,000 in total.",
		earned = function(s: Source): boolean
			return num(s.stats.totalEarned) >= 25000
		end,
	},
	{
		id = "collector",
		name = "Collector",
		how = "Fill 10 Codex entries.",
		earned = function(s: Source): boolean
			return codexEntries(s) >= 10
		end,
	},
	{
		id = "curator",
		name = "Curator",
		how = "Finish Codex milestone 3.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_milestone_3"] == true
		end,
	},
	{
		id = "gravedigger",
		name = "Grave Digger",
		how = "Dig up the Buried Tailfin.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_BuriedCadillac"] == true
		end,
	},
	{
		id = "restorer",
		name = "Restorer",
		how = "Finish a classic car restoration.",
		earned = function(s: Source): boolean
			return num(s.stats.classicAt) > 0
		end,
	},
	{
		id = "magnate",
		name = "Magnate",
		how = "Reach Tier 3.",
		earned = function(s: Source): boolean
			return s.unlocks["tier_3"] == true
		end,
	},
	{
		id = "regular",
		name = "Regular",
		how = "Reach a 7-day daily streak.",
		earned = function(s: Source): boolean
			return num(s.discoveries["daily_best"]) >= 7
		end,
	},
	{
		id = "samaritan",
		name = "Good Samaritan",
		how = "Rescue 10 stuck vehicles with the winch.",
		earned = function(s: Source): boolean
			return num(s.stats.rescues) >= 10
		end,
	},
	-- From docs/CONTENT/TITLES_TROPHIES.lua.md: the ones saved Codex discoveries or a simple counter already prove.
	{
		id = "hauler",
		name = "Hauler",
		how = "Strip a wreck in your Dismantle Bay.",
		earned = function(s: Source): boolean
			return num(s.stats.bayStrips) >= 1
		end,
	},
	{
		id = "stormchaser",
		name = "Storm Chaser",
		how = "Strip a Storm Wreck.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_StormWreck"] == true
		end,
	},
	{
		id = "nightowl",
		name = "Night Owl",
		how = "Strip a Night Wreck.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_NightWreck"] == true
		end,
	},
	{
		id = "believer",
		name = "Believer",
		how = "Find the Ghost Car.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_GhostWreck"] == true
		end,
	},
	{
		id = "wired",
		name = "Wired",
		how = "Tune the Radio Wreck.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_RadioWreck"] == true
		end,
	},
	{
		id = "pathfinder",
		name = "Pathfinder",
		how = "Discover every place.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_milestone_7"] == true
		end,
	},
	{
		id = "archivist",
		name = "Archivist",
		how = "Fill 15 Codex entries.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_count_15"] == true
		end,
	},
	{
		id = "rarehunter",
		name = "Rare Hunter",
		how = "Complete the Rare Codex page.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_milestone_3"] == true
		end,
	},
	{
		id = "insider",
		name = "Insider",
		how = "Complete the Secrets Codex page.",
		earned = function(s: Source): boolean
			return s.discoveries["codex_milestone_6"] == true
		end,
	},
} :: { Title }

function Titles.byId(id: string): Title?
	for _, title in Titles.LIST do
		if title.id == id then
			return title
		end
	end
	return nil
end

function Titles.selKey(id: string): string
	return "title_sel_" .. id
end

-- The chosen title id if it is still earned, else "scrapper".
function Titles.selected(s: Source): string
	for _, title in Titles.LIST do
		if s.unlocks[Titles.selKey(title.id)] and title.earned(s) then
			return title.id
		end
	end
	return "scrapper"
end

return Titles
