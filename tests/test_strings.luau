-- Offline tests for centralised localisation Strings module (G15).
local load = newServer({}, nil)
local Strings = load("Strings")

for key, value in Strings.TEXT do
	check(typeof(value) == "string" and #value > 0, "Strings.TEXT[" .. key .. "] non-empty")
	check(Strings.t(key) == value, "Strings.t(" .. key .. ") returns exact value")
end

check(
	Strings.t("MISSING_DEMO_KEY") == "MISSING_DEMO_KEY",
	"unknown key falls back safely to key name"
)
check(Strings.fmt("PARTS_BUY_FMT", "$600") == "Buy $600", "Strings.fmt formats buy label")
check(Strings.fmt("SHOP_OWNED_COUNT_FMT", 3) == "Owned: 3", "Strings.fmt formats owned count")

local tips = Strings.loadingTips()
check(#tips >= 10, "loading tips non-empty")
for i, tip in tips do
	check(typeof(tip) == "string" and #tip > 0, "tip " .. i .. " non-empty")
end
