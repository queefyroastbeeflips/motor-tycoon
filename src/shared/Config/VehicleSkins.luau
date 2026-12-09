--!strict
-- Vehicle skins (docs/DESIGN/VEHICLE_SKINS.md). Data only for now: nothing reads it until the Vehicle crate and the
-- garage preview are built (flag vehicleSkins). A skin is a paint colour plus finish, stripe, wheel and light colours.
-- All odds are TEST VALUES; what is shown and what is rolled must be these same numbers.

local VehicleSkins = {}

export type Skin = {
	id: string,
	name: string,
	group: string, -- "base" | "earned" | "crate"
	rarity: number, -- 1 Common .. 6 Mythic (crate skins), 0 for base and earned
	color: Color3,
	finish: string, -- "gloss" | "matte" | "metallic" | "chrome" | "shift" | "glow" | "glass"
	stripe: Color3?,
	wheel: Color3?,
	light: Color3?,
	glow: Color3?, -- rarity glow or effect colour
	note: string?,
}

VehicleSkins.RARITIES = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }

-- Percent per rarity in the Vehicle crate, Common first. Adds up to 100.
VehicleSkins.ODDS = { 54, 28, 12, 4, 1.5, 0.5 }
VehicleSkins.PITY_RARE_AT = 10 -- this many rolls without a Rare or better makes the next one certain
VehicleSkins.PITY_EPIC_AT = 30 -- same for Epic or better; Mythic has no pity
VehicleSkins.PRICE_BOLTS = 4

local function skin(
	id: string,
	name: string,
	group: string,
	rarity: number,
	color: Color3,
	finish: string,
	extra: {
		stripe: Color3?,
		wheel: Color3?,
		light: Color3?,
		glow: Color3?,
		note: string?,
	}?
): Skin
	return {
		id = id,
		name = name,
		group = group,
		rarity = rarity,
		color = color,
		finish = finish,
		stripe = if extra then extra.stripe else nil,
		wheel = if extra then extra.wheel else nil,
		light = if extra then extra.light else nil,
		glow = if extra then extra.glow else nil,
		note = if extra then extra.note else nil,
	}
end

local rgb = Color3.fromRGB
local WHITE = rgb(235, 232, 220)
local GOLD = rgb(212, 175, 55)

VehicleSkins.SKINS = {
	-- Base skins: free, pick any (same colours as Config/Paint).
	skin("base_red", "Fire Red", "base", 0, rgb(190, 45, 45), "gloss"),
	skin("base_blue", "Ocean Blue", "base", 0, rgb(45, 95, 180), "gloss"),
	skin("base_green", "Forest Green", "base", 0, rgb(50, 130, 70), "gloss"),
	skin("base_yellow", "Sun Yellow", "base", 0, rgb(230, 190, 50), "gloss"),
	skin("base_midnight", "Midnight", "base", 0, rgb(40, 42, 55), "gloss"),
	skin("base_pearl", "Pearl White", "base", 0, rgb(225, 225, 230), "gloss"),
	-- Earned skins: play, never paid.
	skin(
		"earn_rush",
		"Rush Orange",
		"earned",
		0,
		rgb(255, 120, 20),
		"gloss",
		{ note = "Scrap Rush reward" }
	),
	skin(
		"earn_teal",
		"Daily Teal",
		"earned",
		0,
		rgb(30, 170, 160),
		"gloss",
		{ note = "Day 3 of a daily streak" }
	),
	skin(
		"earn_tailfin",
		"Tailfin Pink",
		"earned",
		0,
		rgb(240, 150, 180),
		"gloss",
		{ note = "Dig up the Buried Tailfin" }
	),
	skin(
		"earn_gold",
		"Collector Gold",
		"earned",
		0,
		GOLD,
		"metallic",
		{ note = "10 Codex entries" }
	),
	-- Crate: Common
	skin("c_sandstorm", "Sandstorm", "crate", 1, rgb(196, 170, 120), "matte"),
	skin("c_olive", "Matte Olive", "crate", 1, rgb(94, 104, 60), "matte"),
	skin("c_primer", "Primer Grey", "crate", 1, rgb(120, 122, 126), "matte"),
	skin("c_barn", "Barn Red", "crate", 1, rgb(140, 40, 30), "matte"),
	-- Uncommon
	skin("u_candy", "Candy Apple", "crate", 2, rgb(215, 10, 55), "gloss"),
	skin("u_teal", "Ocean Teal", "crate", 2, rgb(20, 120, 130), "metallic"),
	skin(
		"u_hazard",
		"Hazard Orange",
		"crate",
		2,
		rgb(240, 130, 20),
		"gloss",
		{ stripe = rgb(30, 30, 32) }
	),
	-- Rare
	skin(
		"r_racing",
		"Racing Stripe",
		"crate",
		3,
		rgb(20, 60, 140),
		"gloss",
		{ stripe = WHITE, glow = rgb(60, 130, 230) }
	),
	skin(
		"r_twotone",
		"Two-Tone Roof",
		"crate",
		3,
		rgb(170, 60, 40),
		"gloss",
		{ stripe = WHITE, glow = rgb(60, 130, 230) }
	),
	skin(
		"r_guild",
		"Guild Livery",
		"crate",
		3,
		rgb(40, 90, 60),
		"gloss",
		{ stripe = GOLD, glow = rgb(60, 130, 230) }
	),
	-- Epic
	skin(
		"e_chrome",
		"Chrome",
		"crate",
		4,
		rgb(205, 212, 220),
		"chrome",
		{ wheel = rgb(205, 212, 220), glow = rgb(170, 90, 230) }
	),
	skin(
		"e_pearl",
		"Pearl Shift",
		"crate",
		4,
		rgb(225, 225, 235),
		"shift",
		{ glow = rgb(170, 90, 230) }
	),
	skin(
		"e_night",
		"Night Wreck",
		"crate",
		4,
		rgb(28, 28, 34),
		"matte",
		{ light = rgb(255, 160, 40), glow = rgb(170, 90, 230) }
	),
	-- Legendary
	skin(
		"l_hubcap",
		"Gold Hubcap",
		"crate",
		5,
		GOLD,
		"metallic",
		{ wheel = GOLD, glow = rgb(255, 170, 30) }
	),
	skin(
		"l_ghostneon",
		"Neon Ghost",
		"crate",
		5,
		rgb(30, 34, 44),
		"glow",
		{ stripe = rgb(60, 255, 200), glow = rgb(255, 170, 30) }
	),
	-- Mythic: insanely rare
	skin(
		"m_gold",
		"Solid Gold",
		"crate",
		6,
		rgb(235, 190, 60),
		"chrome",
		{ wheel = GOLD, glow = rgb(255, 80, 120), note = "Sparkle while driving" }
	),
	skin(
		"m_aurora",
		"Aurora",
		"crate",
		6,
		rgb(60, 200, 150),
		"shift",
		{
			stripe = rgb(150, 90, 240),
			glow = rgb(255, 80, 120),
			note = "Slow green to violet shift",
		}
	),
	skin(
		"m_blackhole",
		"Black Hole",
		"crate",
		6,
		rgb(10, 8, 14),
		"matte",
		{ light = rgb(170, 90, 240), glow = rgb(255, 80, 120), note = "Swirling headlights" }
	),
	skin("m_lava", "Lava Flow", "crate", 6, rgb(48, 38, 36), "glow", {
		stripe = rgb(255, 110, 20),
		glow = rgb(255, 80, 120),
		note = "Glowing cracks, ember trail",
	}),
	skin(
		"m_galaxy",
		"Galaxy",
		"crate",
		6,
		rgb(18, 24, 70),
		"glow",
		{ stripe = WHITE, glow = rgb(255, 80, 120), note = "Star specks with a twinkle" }
	),
	skin(
		"m_glass",
		"Glass Ghost",
		"crate",
		6,
		rgb(190, 225, 235),
		"glass",
		{ glow = rgb(255, 80, 120), note = "See-through, still solid to hit" }
	),
} :: { Skin }

VehicleSkins.FOUNDER_ID = "founder" -- never in a crate; only granted to launch players, never sold, never returns

function VehicleSkins.byId(id: string): Skin?
	for _, s in VehicleSkins.SKINS do
		if s.id == id then
			return s
		end
	end
	return nil
end

-- Crate skins of one rarity (1..6).
function VehicleSkins.ofRarity(rarity: number): { Skin }
	local out = {}
	for _, s in VehicleSkins.SKINS do
		if s.group == "crate" and s.rarity == rarity then
			table.insert(out, s)
		end
	end
	return out
end

-- Rolls one skin. r1 picks the rarity (0..100) and r2 the skin inside it (0..1). pityRare and pityEpic count rolls
-- since the last Rare-or-better and Epic-or-better. Returns the skin and its rarity.
function VehicleSkins.roll(
	r1: number,
	r2: number,
	pityRare: number,
	pityEpic: number
): (Skin, number)
	local rarity = #VehicleSkins.ODDS
	local acc = 0
	for i, pct in VehicleSkins.ODDS do
		acc += pct
		if r1 < acc then
			rarity = i
			break
		end
	end
	if pityEpic + 1 >= VehicleSkins.PITY_EPIC_AT and rarity < 4 then
		rarity = 4
	elseif pityRare + 1 >= VehicleSkins.PITY_RARE_AT and rarity < 3 then
		rarity = 3
	end
	local list = VehicleSkins.ofRarity(rarity)
	local pick = list[math.min(#list, math.floor(r2 * #list) + 1)]
	return pick, rarity
end

return VehicleSkins
