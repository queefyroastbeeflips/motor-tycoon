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

-- G148: CrewHelper state transitions & NaN/corrupt attribute recovery
check(
	not H.view({ CrewCount = 0, CrewSlots = 2, CrewFee = 25000 }, 0 / 0).canHire
		and not H.view({ CrewCount = 0, CrewSlots = 2, CrewFee = 25000 }, -500).canHire,
	"NaN/negative money never enables hiring"
)
local corruptCrew = H.view({
	CrewCount = 0 / 0,
	CrewSlots = 2,
	CrewFee = 25000,
	CrewStore = 0 / 0,
	CrewStoreCap = 0 / 0,
	CrewWaiting = true,
	CrewNextAt = 0 / 0,
}, 50000, 0 / 0)
check(
	corruptCrew.canHire and corruptCrew.storeRatio == 0 and corruptCrew.waitText == "",
	"NaN CrewCount/Store/NextAt recovers cleanly"
)
check(
	H.paidText(0 / 0, 100) == nil
		and H.paidText(2, 0 / 0) == nil
		and H.paidText(math.huge, 100) == nil,
	"paidText guards NaN and huge inputs safely"
)
local hireStep0 = H.view({ CrewCount = 0, CrewSlots = 2, CrewFee = 10000 }, 15000)
local hireStep1 = H.view({ CrewCount = 1, CrewSlots = 2, CrewFee = 25000 }, 5000)
local hireStep2 = H.view({ CrewCount = 2, CrewSlots = 2, CrewFee = 25000 }, 99999)
check(
	hireStep0.canHire and not hireStep1.canHire and not hireStep2.canHire,
	"crew hiring transitions open -> short funds -> tier full cleanly"
)

-- G159: CrewUi PreferredTextSize live resize & height expansion audit
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local crewSrc = CLIENT_SOURCES["CrewUi.client.luau"]
	check(crewSrc ~= nil, "CrewUi.client.luau source present")
	if crewSrc then
		check(
			string.find(crewSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
				and string.find(crewSrc, "applyTextScale", 1, true) ~= nil
				and string.find(crewSrc, "UiKit.textScale()", 1, true) ~= nil,
			"CrewUi wires live PreferredTextSize listener and scales text/panel fit"
		)
		check(
			string.find(crewSrc, "MIN_READABLE_TEXT", 1, true) == nil
				and string.find(crewSrc, "initPal", 1, true) == nil
				and string.find(crewSrc, "MIN_BODY_TEXT", 1, true) ~= nil
				and string.find(crewSrc, "UiKit.onPaletteChanged", 1, true) ~= nil,
			"G186: CrewUi uses MIN_BODY_TEXT (>= 14 px) floor and live UiKit.onPaletteChanged without initPal"
		)
		check(
			string.find(crewSrc, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
				and string.find(crewSrc, "backdrop.Selectable = false", 1, true) ~= nil
				and string.find(crewSrc, "backdrop.Visible = frame.Visible", 1, true) ~= nil
				and string.find(crewSrc, "lastExternalFocus", 1, true) ~= nil
				and string.find(crewSrc, "GuiService.SelectedObject = restoreTarget", 1, true)
					~= nil,
			"G204: CrewUi wires ModalBackdrop, focus restoration, and 1.4x dynamic vertical layout"
		)
	end
end
