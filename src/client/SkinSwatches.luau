--!strict
-- Paint, finish, decal, and plate metadata matching assets/ui/skins/manifest.json & Config/VehicleSkins (G21).
local SkinSwatches = {}

local BASE_COLOR = Color3.fromRGB(95, 105, 125)

SkinSwatches.RARITY_COLORS = {
	[0] = BASE_COLOR,
	[1] = Color3.fromRGB(130, 140, 155), -- Common
	[2] = Color3.fromRGB(65, 175, 95), -- Uncommon
	[3] = Color3.fromRGB(60, 130, 230), -- Rare
	[4] = Color3.fromRGB(170, 90, 230), -- Epic
	[5] = Color3.fromRGB(255, 170, 30), -- Legendary
	[6] = Color3.fromRGB(255, 80, 120), -- Mythic
} :: { [number]: Color3 }

SkinSwatches.RARITY_LABELS = {
	[0] = "Standard",
	[1] = "Common",
	[2] = "Uncommon",
	[3] = "Rare",
	[4] = "Epic",
	[5] = "Legendary",
	[6] = "Mythic",
} :: { [number]: string }

export type PlatePreset = { id: string, code: string, tag: string, bg: Color3, fg: Color3 }

SkinSwatches.PLATES = {
	{
		id = "plate_westfield",
		code = "WF-0100",
		tag = "SALVAGE",
		bg = Color3.fromRGB(236, 232, 216),
		fg = Color3.fromRGB(36, 54, 110),
	},
	{
		id = "plate_ironworks",
		code = "IW-404",
		tag = "HEAVY",
		bg = Color3.fromRGB(215, 108, 36),
		fg = Color3.fromRGB(26, 28, 34),
	},
	{
		id = "plate_pineridge",
		code = "PR-772",
		tag = "TIMBER",
		bg = Color3.fromRGB(52, 92, 54),
		fg = Color3.fromRGB(242, 236, 214),
	},
	{
		id = "plate_gold",
		code = "GOLD-1",
		tag = "CODEX",
		bg = Color3.fromRGB(212, 175, 55),
		fg = Color3.fromRGB(28, 24, 16),
	},
	{
		id = "plate_founder",
		code = "LNCH-1",
		tag = "LAUNCH",
		bg = Color3.fromRGB(24, 28, 36),
		fg = Color3.fromRGB(255, 205, 60),
	},
} :: { PlatePreset }

function SkinSwatches.rarityColor(rarity: number?): Color3
	if typeof(rarity) == "number" and SkinSwatches.RARITY_COLORS[rarity] then
		return SkinSwatches.RARITY_COLORS[rarity]
	end
	return BASE_COLOR
end

function SkinSwatches.rarityLabel(rarity: number?): string
	if typeof(rarity) == "number" and SkinSwatches.RARITY_LABELS[rarity] then
		return SkinSwatches.RARITY_LABELS[rarity]
	end
	return "Standard"
end

function SkinSwatches.finishLabel(finish: string?): string
	if typeof(finish) == "string" and finish ~= "" then
		return string.upper(finish)
	end
	return "GLOSS"
end

function SkinSwatches.matchPaint(paintName: string, vehicleSkins: any): any?
	if typeof(vehicleSkins) ~= "table" or typeof(vehicleSkins.SKINS) ~= "table" then
		return nil
	end
	for _, entry in vehicleSkins.SKINS do
		if entry.name == paintName then
			return entry
		end
	end
	if paintName == "Chrome" then
		return vehicleSkins.byId and vehicleSkins.byId("e_chrome")
	elseif paintName == "Candy Apple" then
		return vehicleSkins.byId and vehicleSkins.byId("u_candy")
	elseif paintName == "Launch Silver" then
		return vehicleSkins.byId and vehicleSkins.byId("c_primer")
	end
	return nil
end

function SkinSwatches.decorateSwatch(
	button: GuiButton,
	finish: string?,
	rarity: number?,
	stripeColor: Color3?,
	glowColor: Color3?,
	selected: boolean?
)
	local stroke = button:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = if selected then 2.5 else 1.5
	stroke.Color = if selected
		then Color3.fromRGB(255, 255, 255)
		else (glowColor or SkinSwatches.rarityColor(rarity))
	stroke.Transparency = if selected then 0 else 0.15
	stroke.Parent = button

	if stripeColor then
		local bar = Instance.new("Frame")
		bar.Name = "StripeAccent"
		bar.Size = UDim2.fromScale(0.24, 1)
		bar.Position = UDim2.fromScale(0.68, 0)
		bar.BackgroundColor3 = stripeColor
		bar.BorderSizePixel = 0
		bar.ZIndex = button.ZIndex + 1
		bar.Parent = button
	end

	local badge = Instance.new("TextLabel")
	badge.Name = "FinishTag"
	badge.AnchorPoint = Vector2.new(1, 1)
	badge.Position = UDim2.new(1, -2, 1, -2)
	badge.Size = UDim2.fromOffset(44, 14)
	badge.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
	badge.BackgroundTransparency = 0.2
	badge.Font = Enum.Font.GothamBold
	badge.TextColor3 = Color3.fromRGB(246, 246, 240)
	badge.TextScaled = true
	badge.Text = SkinSwatches.finishLabel(finish)
	badge.ZIndex = button.ZIndex + 2
	badge.Parent = button
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = badge
end

return SkinSwatches
