--!strict
-- Garage cosmetics: paint colors for the player's truck. The chosen color is saved as
-- unlocks["paint_<index>"] = true (exactly one set); no key means the truck's default color.
-- Purely visual: does not touch handling or cargo.

local Paint = {}

Paint.COLORS = {
	{ name = "Fire Red", color = Color3.fromRGB(190, 45, 45) },
	{ name = "Ocean Blue", color = Color3.fromRGB(45, 95, 180) },
	{ name = "Forest Green", color = Color3.fromRGB(50, 130, 70) },
	{ name = "Sun Yellow", color = Color3.fromRGB(230, 190, 50) },
	{ name = "Midnight", color = Color3.fromRGB(40, 42, 55) },
	{ name = "Pearl White", color = Color3.fromRGB(225, 225, 230) },
	-- Codex reward: locked until the player has this many Codex entries.
	{ name = "Collector Gold", color = Color3.fromRGB(212, 175, 55), requiresEntries = 10 },
	-- Scrap Rush reward: locked until discoveries["rush_orange"] is set.
	{
		name = "Rush Orange",
		color = Color3.fromRGB(255, 120, 20),
		requiresDiscovery = "rush_orange",
	},
	-- Secret reward: dig up the Buried Tailfin.
	{
		name = "Tailfin Pink",
		color = Color3.fromRGB(240, 150, 180),
		requiresDiscovery = "codex_BuriedCadillac",
	},
	-- Daily streak reward: day 3 of a streak sets discoveries["daily_tint"].
	-- Keep new entries at the END: saved paint_<index> keys depend on the order.
	{
		name = "Daily Teal",
		color = Color3.fromRGB(30, 170, 160),
		requiresDiscovery = "daily_tint",
	},
	-- Paint Crate colours (Config/Rolls): usable while the player owns at least one of the item.
	{
		name = "Sandstorm",
		color = Color3.fromRGB(196, 170, 120),
		requiresItem = "paint_sandstorm",
	},
	{ name = "Matte Olive", color = Color3.fromRGB(94, 104, 60), requiresItem = "paint_olive" },
	{ name = "Candy Apple", color = Color3.fromRGB(215, 10, 55), requiresItem = "paint_candy" },
	{ name = "Chrome", color = Color3.fromRGB(205, 212, 220), requiresItem = "paint_chrome" },
	-- Code reward (Config/Codes LAUNCH).
	{
		name = "Launch Silver",
		color = Color3.fromRGB(176, 184, 196),
		requiresDiscovery = "code_LAUNCH",
	},
	-- Free cosmetic track (Config/CosmeticTrack, C94). Order matters: append only.
	{
		name = "Track Slate",
		color = Color3.fromRGB(84, 98, 112),
		requiresDiscovery = "track_slate",
	},
	{
		name = "Track Ember",
		color = Color3.fromRGB(200, 80, 30),
		requiresDiscovery = "track_ember",
	},
	{
		name = "Track Royal",
		color = Color3.fromRGB(70, 50, 150),
		requiresDiscovery = "track_royal",
	},
} :: {
	{
		name: string,
		color: Color3,
		requiresEntries: number?,
		requiresDiscovery: string?,
		requiresItem: string?,
	}
}

function Paint.key(index: number): string
	return "paint_" .. index
end

-- The saved color index (1..#COLORS) or nil for the default color.
function Paint.activeIndex(unlocks: { [string]: boolean }): number?
	for i = 1, #Paint.COLORS do
		if unlocks[Paint.key(i)] then
			return i
		end
	end
	return nil
end

return Paint
