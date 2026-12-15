--!strict
-- Player settings (docs/LAUNCH_SPECS.md L4, SYSTEMS_SPEC section 56). Saved in data.settings (schema v14): only the
-- keys the player changed; everything else is the default. The server checks every change with Settings.clean and
-- mirrors the saved values to player attributes "Setting_<key>"; client scripts read Settings.get(player, key).
-- `shown` = the panel offers it. A setting with nothing in the game that uses it yet stays hidden (no dead switches):
-- music and ambient wait for music and ambient sounds, cameraSensitivity because a script cannot change the Roblox camera speed (players use the Roblox menu).
local Settings = {}

export type Def = {
	key: string,
	label: string,
	kind: "slider" | "toggle",
	default: number | boolean,
	phoneDefault: (number | boolean)?,
	min: number?,
	max: number?,
	shown: boolean,
}

Settings.ATTR = "Setting_"
Settings.STEP = 0.1 -- slider buttons move by this much

Settings.DEFS = {
	{
		key = "sfxVolume",
		label = "Sound effects",
		kind = "slider",
		default = 0.8,
		min = 0,
		max = 1,
		shown = true,
	},
	{
		key = "musicVolume",
		label = "Music",
		kind = "slider",
		default = 0.6,
		min = 0,
		max = 1,
		shown = false,
	},
	{
		key = "ambientVolume",
		label = "Ambience",
		kind = "slider",
		default = 0.6,
		min = 0,
		max = 1,
		shown = false,
	},
	{
		key = "reducedMotion",
		label = "Reduced motion",
		kind = "toggle",
		default = false,
		shown = true,
	},
	{
		key = "lowGraphics",
		label = "Low graphics (no dust)",
		kind = "toggle",
		default = false,
		shown = true,
	},
	{
		key = "sprintToggle",
		label = "Sprint key toggles",
		kind = "toggle",
		default = false,
		phoneDefault = true,
		shown = true,
	},
	{
		key = "cameraSensitivity",
		label = "Camera speed",
		kind = "slider",
		default = 1,
		min = 0.5,
		max = 2,
		shown = false,
	},
	{
		key = "showNameplates",
		label = "Other players' names",
		kind = "toggle",
		default = true,
		shown = true,
	},
	-- C72: the guidance beam is off by default (discovery first: world, bulletin board and radio point the way).
	{
		key = "guidanceBeam",
		label = "Guidance beam",
		kind = "toggle",
		default = false,
		shown = true,
	},
	{ key = "hints", label = "First-time tips", kind = "toggle", default = true, shown = true },
	-- Trading (flag trading, docs/TRADING_SPEC.md): off makes the player invisible to trade requests. Hidden while the flag
	-- ships OFF (no dead switch); flip `shown` to true when trading turns on.
	{
		key = "allowTrades",
		label = "Allow trade requests",
		kind = "toggle",
		default = true,
		shown = false,
	},
	{
		key = "autoLights",
		label = "Automatic headlights",
		kind = "toggle",
		default = true,
		shown = true,
	},
} :: { Def }

local byKey: { [string]: Def } = {}
for _, def in Settings.DEFS do
	byKey[def.key] = def
end
Settings.byKey = byKey

-- A checked value for a change from the client, or nil when the key or value is not allowed.
-- Numbers are clamped to the range and snapped to 0.05 so the save stays tidy.
function Settings.clean(key: unknown, value: unknown): (string?, (number | boolean)?)
	if typeof(key) ~= "string" then
		return nil, nil
	end
	local def = byKey[key]
	if not def then
		return nil, nil
	end
	if def.kind == "toggle" then
		if typeof(value) ~= "boolean" then
			return nil, nil
		end
		return key, value
	end
	if typeof(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return nil, nil
	end
	local snapped = math.floor(value * 20 + 0.5) / 20
	return key, math.clamp(snapped, def.min or 0, def.max or 1)
end

-- The default for this device.
function Settings.default(key: string, isPhone: boolean): (number | boolean)?
	local def = byKey[key]
	if not def then
		return nil
	end
	if isPhone and def.phoneDefault ~= nil then
		return def.phoneDefault
	end
	return def.default
end

-- Every setting: the saved value when it is valid, otherwise the default.
function Settings.resolve(
	saved: { [string]: any }?,
	isPhone: boolean
): { [string]: number | boolean }
	local out: { [string]: number | boolean } = {}
	for _, def in Settings.DEFS do
		local _, value = Settings.clean(def.key, if saved then saved[def.key] else nil)
		out[def.key] = if value ~= nil
			then value
			else Settings.default(def.key, isPhone) :: number | boolean
	end
	return out
end

-- Read one setting on the client (or server) from the player's attributes.
function Settings.get(player: Player, key: string, isPhone: boolean?): number | boolean
	local _, value = Settings.clean(key, player:GetAttribute(Settings.ATTR .. key))
	if value ~= nil then
		return value
	end
	return Settings.default(key, isPhone == true) :: number | boolean
end

return Settings
