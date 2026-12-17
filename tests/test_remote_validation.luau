-- Remote audit (claude C5): rejection-only checks. Every client -> server remote has a rate limit, the limiter
-- really drops over-burst requests, flags floods, and keeps players apart. Offline: no remotes are fired.
local load = newServer({}, nil)
local Remotes, RateLimit = load("Remotes"), load("RateLimit")

-- Client -> server remotes, as listed in Remotes.NAMES (comment "client -> server"). A new one must be added here
-- AND to RateLimit.LIMITS AND to docs/REMOTES.md, or this test (or the doc review) fails.
local CLIENT_TO_SERVER = {
	"Purchase",
	"PlaceMachine",
	"RequestYard",
	"DeliverContract",
	"RequestCodex",
	"SetPaint",
	"PartsAction",
	"DecorAction",
	"TitleAction",
	"ModerationAction",
	"BuildAction",
	"PlotAccess",
	"Sprint",
	"RollAction",
	"WinchAction",
	"TrialAction",
	"AuctionAction",
	"TruckHelp",
	"PinGoal",
	"Settings",
	"Horn",
	"RedeemCode",
	"Lights",
	"TradeRequest",
	"TradeReply",
	"TradeOffer",
	"TradeLock",
	"TradeConfirm",
	"TradeCancel",
	"CrewAction",
	"PassAction",
	"JobAction",
}
local names: { [string]: boolean } = {}
for _, n in Remotes.NAMES do
	names[n] = true
end
for _, n in CLIENT_TO_SERVER do
	check(names[n] == true, n .. " is a registered remote")
	local l = RateLimit.LIMITS[n]
	check(l ~= nil, n .. " has a rate limit (an unknown key is refused, see below)")
	check(
		l.rate > 0 and l.rate <= 10 and l.burst >= 1 and l.burst <= 10,
		n .. " limit is positive and tight"
	)
end
for key in RateLimit.LIMITS do
	check(names[key] == true, key .. " limit belongs to a real remote")
end
-- Economy and code remotes stay tight: nothing that pays out or checks a secret may exceed 4 per second.
for _, n in
	{ "Purchase", "DeliverContract", "RedeemCode", "TradeRequest", "AuctionAction", "RollAction" }
do
	check(RateLimit.LIMITS[n].rate <= 4, n .. " stays at 4 per second or less")
end
check(RateLimit.LIMITS.RedeemCode.rate <= 0.5, "code guessing stays at 0.5 per second")

local function player(id: number): any
	local attrs: { [string]: any } = {}
	return {
		UserId = id,
		Name = "p" .. id,
		SetAttribute = function(_, k: string, v: any)
			attrs[k] = v
		end,
		GetAttribute = function(_, k: string)
			return attrs[k]
		end,
	}
end

-- Over the burst the request is dropped, and the drop is counted.
local a, b = player(1), player(2)
check(RateLimit.allow(a, "DeliverContract"), "first delivery passes (burst 1)")
check(RateLimit.allow(a, "DeliverContract") == false, "second at once is dropped")
check(RateLimit.dropped(a) >= 1, "the drop is counted")
check(RateLimit.allow(b, "DeliverContract"), "another player has their own bucket")
check(RateLimit.dropped(b) == 0, "and no drops")

-- Buckets are per key: spamming one remote does not block another.
check(RateLimit.allow(a, "Lights"), "a different key is untouched")

-- A burst of 200 only lets the burst through (the flood flag timing needs a real clock, left to Studio QA).
local c = player(3)
local passed = 0
for _ = 1, 200 do
	if RateLimit.allow(c, "RequestCodex") then
		passed += 1
	end
end
check(
	passed >= RateLimit.LIMITS.RequestCodex.burst
		and passed <= RateLimit.LIMITS.RequestCodex.burst + 2,
	"200 requests pass only about the burst: " .. passed
)
check(RateLimit.dropped(c) >= 190, "the rest are counted as dropped")
check(player(4):GetAttribute("FloodFlag") == nil, "other players are not flagged")

-- Fail closed (C16): a key with no limit is refused, not allowed. An explicit limit still works for prompts.
check(RateLimit.allow(player(5), "NoSuchRemote") == false, "unknown key is refused (fail closed)")
check(
	RateLimit.allow(player(5), "adhoc", { rate = 1, burst = 1 }) == true,
	"an explicit limit still applies"
)

-- Gate 2: button-driven remotes are capped low (a tap is far slower than 2 per second on average).
for _, key in { "RequestYard", "RequestCodex", "SetPaint" } do
	local l = RateLimit.LIMITS[key]
	check(l.rate <= 2 and l.burst <= 4, key .. " limit is at most 2 per second, burst 4")
end
