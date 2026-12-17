-- C111: CrewHelper view states from real attribute-shaped input.
local load = newServer({}, nil)
local H = load("CrewHelper")
local v = H.view({
	CrewCount = 0,
	CrewSlots = 2,
	CrewFee = 25000,
	CrewWage = 0,
	CrewStore = 0,
	CrewStoreCap = 5000,
}, 30000)
check(v.canHire and v.hireText == "Hire - $25,000" and v.summary == "0 of 2 crew", "can hire")
check(
	not H.view({ CrewCount = 0, CrewSlots = 2, CrewFee = 25000 }, 100).canHire,
	"poor cannot hire"
)
check(
	H.view({ CrewCount = 0, CrewSlots = 2, CrewFee = 25000 }, 100).hint == "Need $25,000 to hire.",
	"money hint"
)
check(
	H.view({ CrewCount = 2, CrewSlots = 2, CrewFee = 1 }, 1e9).hint == "Crew full for this tier.",
	"full"
)
check(H.view({}, 1e9).hireText == "Locked" and not H.view({}, 1e9).canHire, "tier locked")
-- C145: waiting line
local ww = H.view(
	{ CrewCount = 2, CrewSlots = 2, CrewWage = 3000, CrewWaiting = true, CrewNextAt = 1000 },
	0,
	700
)
check(
	ww.waitText == "Waiting for wages: $3,000 due in 5:00",
	"waiting text with countdown: " .. ww.waitText
)
check(
	H.view({ CrewCount = 2, CrewWaiting = true, CrewWage = 5 }, 0).waitText
		== "Waiting for wages: $5 due",
	"no clock"
)
check(H.view({ CrewCount = 2, CrewWaiting = false }, 0).waitText == "", "paid shows nothing")
check(H.view({ CrewCount = 0, CrewWaiting = true }, 0).waitText == "", "no crew shows nothing")
check(
	H.view({ CrewCount = 2, CrewWaiting = true, CrewNextAt = 10 }, 0, 99).waitText:find("0:00")
		~= nil,
	"overdue clamps to 0:00"
)
local w = H.view(
	{ CrewCount = 2, CrewSlots = 2, CrewWage = 3000, CrewStore = 2500, CrewStoreCap = 5000 },
	0
)
check(w.storeRatio == 0.5 and w.wageText == "Wages $3,000 per 10 min", "store and wage text")
check(H.view({ CrewStore = -4, CrewStoreCap = 10 }, 0).storeRatio == 0, "negative reads 0")

-- C150 (manager): paid toast text
check(H.paidText(3, 4500) == "Crew paid $4,500 (3 workers)", tostring(H.paidText(3, 4500)))
check(H.paidText(1, 20) == "Crew paid $20 (1 worker)", "singular")
check(H.paidText(0, 20) == nil and H.paidText(2, 0) == nil, "nothing paid")
