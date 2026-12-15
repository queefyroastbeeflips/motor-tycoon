-- Offline tests for SkinSwatches rarity borders, finishes, plate presets, and Paint.COLORS alignment (G21).
local load = newServer({}, nil)
local SkinSwatches = load("SkinSwatches")
local VehicleSkins = load("VehicleSkins")
local Paint = load("Paint")

check(#SkinSwatches.PLATES == 5, "5 region/special number plate presets present")
for _, plate in SkinSwatches.PLATES do
	check(#plate.code > 0 and #plate.tag > 0, "plate preset valid: " .. plate.id)
end

for _, skin in VehicleSkins.SKINS do
	local col = SkinSwatches.rarityColor(skin.rarity)
	local lbl = SkinSwatches.rarityLabel(skin.rarity)
	local fin = SkinSwatches.finishLabel(skin.finish)
	check(col ~= nil, "skin rarity color exists: " .. skin.id)
	check(#lbl > 0, "skin rarity label non-empty: " .. skin.id)
	check(#fin > 0, "skin finish label non-empty: " .. skin.id)
end

for _, paint in Paint.COLORS do
	local matched = SkinSwatches.matchPaint(paint.name, VehicleSkins)
	check(matched ~= nil, "Paint swatch maps to VehicleSkins finish: " .. paint.name)
end
