--!strict
-- Trophy mounts (truck-as-the-game idea): a rare Codex find becomes a permanent part on your truck that every
-- player can see. The mount shows once discoveries["codex_<id>"] is set, so selling the item never removes it.
-- Positions are in chassis space (front is -Z, the cab roof is at y 4, the bed top at y 1.1).
-- mirror = true builds a copy on each side of the truck; its x is then the gap outside the body.

export type Mount = {
	id: string, -- Codex id (see Config/Codex)
	name: string,
	part: string, -- what it looks like, for the HUD and docs
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material,
	transparency: number?,
	shape: Enum.PartType?,
	mirror: boolean?,
}

local Trophies: { Mount } = {
	{
		id = "ChromeTrim",
		name = "Chrome Trim",
		part = "chrome strips along the bed",
		size = Vector3.new(0.2, 0.35, 5),
		pos = Vector3.new(0.15, 1.5, 3),
		color = Color3.fromRGB(225, 230, 240),
		material = Enum.Material.Metal,
		mirror = true,
	},
	{
		id = "GoldWire",
		name = "Gold Wire",
		part = "gold light bar on the cab roof",
		size = Vector3.new(3, 0.35, 0.7),
		pos = Vector3.new(0, 4.2, -4.3),
		color = Color3.fromRGB(240, 190, 50),
		material = Enum.Material.Metal,
	},
	{
		id = "VintageBadge",
		name = "Vintage Badge",
		part = "gold badge on the front of the cab",
		size = Vector3.new(1.3, 1.3, 0.15),
		pos = Vector3.new(0, 2.4, -5.58),
		color = Color3.fromRGB(255, 205, 70),
		material = Enum.Material.Neon,
	},
	{
		id = "SpectralChrome",
		name = "Spectral Chrome",
		part = "a ghostly orb floating over the cab",
		size = Vector3.new(1.3, 1.3, 1.3),
		pos = Vector3.new(0, 6.2, -3),
		color = Color3.fromRGB(150, 235, 255),
		material = Enum.Material.Neon,
		transparency = 0.45,
		shape = Enum.PartType.Ball,
	},
	{
		id = "BuriedCadillac",
		name = "Buried Cadillac",
		part = "tail fins at the back of the bed",
		size = Vector3.new(0.3, 2.2, 1.4),
		pos = Vector3.new(-0.4, 2.2, 5.5),
		color = Color3.fromRGB(245, 235, 215),
		material = Enum.Material.Metal,
		mirror = true,
	},
	{
		id = "RadioWreck",
		name = "Radio Wreck",
		part = "a tall radio antenna",
		size = Vector3.new(0.12, 3.2, 0.12),
		pos = Vector3.new(-1.4, 5.6, -2),
		color = Color3.fromRGB(60, 60, 65),
		material = Enum.Material.Metal,
	},
}

return Trophies
