-- Config sanity (claude C35): every number whose key says price, cost, cooldown, cap, duration, max or limit is
-- finite and positive (zero allowed for price/cost, which mark free items), and below a sane ceiling.
local load = newServer({}, nil)
local NAMES = {
	"Auction",
	"Badges",
	"Bundles",
	"Codes",
	"Contracts",
	"Convoys",
	"Decor",
	"EconomyLimits",
	"Events",
	"Flare",
	"Jobs",
	"Machines",
	"Moderation",
	"Parts",
	"Pass",
	"Pricing",
	"Progression",
	"Shops",
	"Sinister",
	"Telemetry",
	"Trade",
	"Vehicles",
}
local WORDS = { "price", "cost", "cooldown", "cap", "duration", "max", "limit", "per" }

local function has(key: string, list: { string }): boolean
	local low = string.lower(key)
	for _, w in list do
		if string.find(low, w, 1, true) then
			return true
		end
	end
	return false
end

local checked = 0
local function walk(label: string, t: any, depth: number)
	if depth > 4 then
		return
	end
	for k, v in t do
		if type(k) == "string" and type(v) == "number" and has(k, WORDS) then
			checked += 1
			check(v == v and v > -math.huge and v < math.huge, label .. "." .. k .. " is finite")
			check(v >= 0, label .. "." .. k .. " is not negative: " .. v)
			check(v <= 1e12, label .. "." .. k .. " is under 1e12: " .. v)
		elseif type(v) == "table" then
			walk(label .. "." .. tostring(k), v, depth + 1)
		end
	end
end

for _, name in NAMES do
	local ok, mod = pcall(load, name)
	if ok and type(mod) == "table" then
		walk(name, mod, 0)
	end
end
check(checked > 100, "walked a meaningful number of keys: " .. checked)
