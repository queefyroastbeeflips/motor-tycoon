-- Offline tests for G46 Notification toast queue:
-- MAX_VISIBLE_TOASTS / TOAST_LIFE_SECONDS constants, FIFO ordering, queue & active dedupe,
-- bounded overflow eviction, non-overlapping slot geometry, and init.client.luau wiring.
local load = newServer({}, nil)
local HudPolish = load("HudPolish")

-- 1. Constants and visibility guard
check(HudPolish.MAX_VISIBLE_TOASTS == 3, "MAX_VISIBLE_TOASTS == 3")
check(HudPolish.TOAST_LIFE_SECONDS == 4, "TOAST_LIFE_SECONDS == 4")
check(HudPolish.MAX_TOAST_QUEUE == 8, "MAX_TOAST_QUEUE == 8")
check(HudPolish.canShowToast(0), "canShowToast(0) is true")
check(HudPolish.canShowToast(2), "canShowToast(2) is true")
check(not HudPolish.canShowToast(3), "canShowToast(3) is false")
check(not HudPolish.canShowToast(4), "canShowToast(4) is false")

-- 2. FIFO ordering across unique items
local queue = {}
check(not HudPolish.enqueueToast(queue, "", "info"), "empty text rejected")
check(HudPolish.enqueueToast(queue, "Cargo loaded", "cash"), "enqueues first unique item")
check(HudPolish.enqueueToast(queue, "Contract ready", "info"), "enqueues second unique item")
check(HudPolish.enqueueToast(queue, "Low fuel", "error"), "enqueues third unique item")
check(#queue == 3, "three unique items queued")

local p1 = HudPolish.popToast(queue)
local p2 = HudPolish.popToast(queue)
local p3 = HudPolish.popToast(queue)
local p4 = HudPolish.popToast(queue)
check(p1 ~= nil and p1.text == "Cargo loaded" and p1.kind == "cash", "FIFO pop #1 matches")
check(p2 ~= nil and p2.text == "Contract ready" and p2.kind == "info", "FIFO pop #2 matches")
check(p3 ~= nil and p3.text == "Low fuel" and p3.kind == "error", "FIFO pop #3 matches")
check(p4 == nil, "popToast returns nil on empty queue")

-- 3. Dedupe against queued items and activeTexts, plus re-enqueue once cleared
local dedupeQueue = {}
local activeTexts = { "On screen now" }
check(
	HudPolish.enqueueToast(dedupeQueue, "Queued repeat", "info", nil, activeTexts),
	"unique item enqueued"
)
check(
	not HudPolish.enqueueToast(dedupeQueue, "Queued repeat", "error", nil, activeTexts),
	"duplicate already in queue is rejected even with different kind"
)
check(#dedupeQueue == 1, "queue length unchanged after queued duplicate")
check(
	not HudPolish.enqueueToast(dedupeQueue, "On screen now", "info", nil, activeTexts),
	"duplicate matching activeTexts is rejected"
)
check(#dedupeQueue == 1, "queue length unchanged after activeTexts duplicate")

local popped = HudPolish.popToast(dedupeQueue)
check(popped ~= nil and popped.text == "Queued repeat", "popped queued item")
check(
	HudPolish.enqueueToast(dedupeQueue, "Queued repeat", "info", nil, activeTexts),
	"re-enqueue allowed once removed from queue"
)
table.remove(activeTexts, 1)
check(
	HudPolish.enqueueToast(dedupeQueue, "On screen now", "info", nil, activeTexts),
	"re-enqueue allowed once removed from activeTexts"
)

-- 4. Overflow eviction drops oldest queued entry and preserves newest unique entries
local overflowQueue = {}
for i = 1, 5 do
	check(
		HudPolish.enqueueToast(overflowQueue, "Notice " .. i, "info", 3),
		"unique overflow item " .. i .. " accepted"
	)
end
check(#overflowQueue == 3, "overflow queue capped at maxSize 3")
local o1 = HudPolish.popToast(overflowQueue)
local o2 = HudPolish.popToast(overflowQueue)
local o3 = HudPolish.popToast(overflowQueue)
check(o1 ~= nil and o1.text == "Notice 3", "oldest queued item evicted on overflow")
check(o2 ~= nil and o2.text == "Notice 4", "second newest retained on overflow")
check(o3 ~= nil and o3.text == "Notice 5", "newest retained on overflow")

-- 5. Non-overlapping toastSlotTop(1..3) geometry
local slot1 = HudPolish.toastSlotTop(1)
local slot2 = HudPolish.toastSlotTop(2)
local slot3 = HudPolish.toastSlotTop(3)
check(
	slot2 >= slot1 + HudPolish.TOAST_HEIGHT + HudPolish.TOAST_GAP,
	"toastSlotTop(2) clears toastSlotTop(1) by at least height + gap"
)
check(
	slot3 >= slot2 + HudPolish.TOAST_HEIGHT + HudPolish.TOAST_GAP,
	"toastSlotTop(3) clears toastSlotTop(2) by at least height + gap"
)

-- 6. Static wiring check on CLIENT_UI_SOURCES["init.client.luau"]
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(type(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by test runner")
local initSrc = CLIENT_SOURCES["init.client.luau"]
check(type(initSrc) == "string", "init.client.luau present in CLIENT_UI_SOURCES")
check(
	string.find(initSrc, "HudPolish.TOAST_LIFE_SECONDS", 1, true) ~= nil,
	"init.client.luau uses HudPolish.TOAST_LIFE_SECONDS"
)
check(
	string.find(initSrc, "HudPolish.MAX_VISIBLE_TOASTS", 1, true) ~= nil,
	"init.client.luau uses HudPolish.MAX_VISIBLE_TOASTS"
)
check(
	string.find(initSrc, "activeTexts", 1, true) ~= nil,
	"init.client.luau passes activeTexts for active toast dedupe"
)
check(
	string.find(initSrc, "HudPolish.canShowToast", 1, true) ~= nil,
	"init.client.luau checks HudPolish.canShowToast"
)
check(
	string.find(initSrc, "TweenService", 1, true) == nil,
	"init.client.luau does not use TweenService directly"
)
