--!strict
-- Visible cargo (truck-as-the-game idea): crates in the bed and on the trailer that show what you carry.
-- Purely visual, built by the server as massless, non-colliding parts welded to the truck or trailer.

local CargoLook = {
	CRATE_SIZE = Vector3.new(1.6, 1.4, 1.7),
	LAYERS = 2,
	SURFACE_Y = 1.1, -- top of the truck bed in chassis space
	DECK_TOP_Y = 0.3, -- top of the trailer deck in deck space (the deck is 0.6 thick, centred on its origin)
	COLUMN_SPACING = 1.8,
	ROW_SPACING = 1.9,
	COLORS = {
		MixedScrap = Color3.fromRGB(120, 105, 90),
		SteelSheet = Color3.fromRGB(130, 145, 160),
		CopperWire = Color3.fromRGB(190, 110, 60),
		SteelBundle = Color3.fromRGB(70, 80, 95),
		CopperBundle = Color3.fromRGB(225, 125, 50),
		Aluminium = Color3.fromRGB(200, 205, 212),
		AluminiumBundle = Color3.fromRGB(170, 178, 190),
	} :: { [string]: Color3 },
	RARE_COLOR = Color3.fromRGB(240, 200, 60),
	DEFAULT_COLOR = Color3.fromRGB(150, 150, 150),
}

-- Slot positions (x, y, z) in the local space of the bed or deck, layer by layer, row by row.
-- usableWidth and length are in studs; centreZ is the middle of the bed or deck.
function CargoLook.slots(
	usableWidth: number,
	length: number,
	centreZ: number,
	surfaceY: number
): { Vector3 }
	local columns = math.max(1, math.floor(usableWidth / CargoLook.COLUMN_SPACING))
	local rows = math.max(1, math.floor((length - 0.3) / CargoLook.ROW_SPACING))
	local out: { Vector3 } = {}
	for layer = 0, CargoLook.LAYERS - 1 do
		local y = surfaceY + CargoLook.CRATE_SIZE.Y / 2 + layer * CargoLook.CRATE_SIZE.Y
		for r = 1, rows do
			for c = 1, columns do
				local x = (c - (columns + 1) / 2) * CargoLook.COLUMN_SPACING
				local z = centreZ + (r - (rows + 1) / 2) * CargoLook.ROW_SPACING
				table.insert(out, Vector3.new(x, y, z))
			end
		end
	end
	return out
end

-- How many of `total` slots to fill for a load fraction 0..1 (at least one while anything is carried).
function CargoLook.crateCount(loadFraction: number, total: number, hasCargo: boolean): number
	if not hasCargo or total <= 0 then
		return 0
	end
	return math.clamp(math.ceil(loadFraction * total), 1, total)
end

return CargoLook
