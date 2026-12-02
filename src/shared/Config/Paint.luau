--!strict
-- Garage cosmetics: six paint colors for the player's truck. The chosen color is saved as
-- unlocks["paint_<index>"] = true (exactly one set); no key means the truck's default color.
-- Purely visual: does not touch handling or cargo.

local Paint = {}

Paint.COLORS =
	{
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
		-- Secret reward: dig up the Buried Cadillac.
		{
			name = "Cadillac Pink",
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
	} :: { { name: string, color: Color3, requiresEntries: number?, requiresDiscovery: string? } }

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
