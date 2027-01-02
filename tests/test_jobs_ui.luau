-- Offline checks for Daily jobs board states and JobsHelper (G41).
local load = newServer({}, nil)
local JobsHelper = load("JobsHelper")
local Strings = load("Strings")
local UiKit = load("UiKit")
local P = UiKit.PALETTE

-- 1. DailyJobsActive gating: missing (nil) or false stays OFF; only strictly true turns ON.
check(JobsHelper.isBoardActive(nil) == false, "missing DailyJobsActive (nil) is OFF")
check(JobsHelper.isBoardActive(false) == false, "false DailyJobsActive is OFF")
check(JobsHelper.isBoardActive("true") == false, "non-boolean DailyJobsActive is OFF")
check(JobsHelper.isBoardActive(true) == true, "true DailyJobsActive is ON")

check(
	JobsHelper.shouldShowButton(nil, true) == false,
	"JobsButton stays hidden when DailyJobsActive is missing even if state seen"
)
check(
	JobsHelper.shouldShowButton(false, true) == false,
	"JobsButton stays hidden when DailyJobsActive is false"
)
check(
	JobsHelper.shouldShowButton(true, false) == true,
	"JobsButton shows when DailyJobsActive is true"
)

-- 2. Loading, timeout, error/Retry, empty, and ready board states.
check(JobsHelper.TIMEOUT_SECONDS == 4, "4s timeout configured on JobsHelper.TIMEOUT_SECONDS")
check(Strings.t("LOADING") == "Loading...", 'Strings.t("LOADING") is "Loading..."')
check(Strings.t("RETRY") == "Retry", 'Strings.t("RETRY") is "Retry"')
check(#Strings.t("JOBS_LOAD_ERROR") > 0, "JOBS_LOAD_ERROR string is non-empty")

check(
	JobsHelper.resolveBoardState({ isLoading = true, errorText = nil, rows = nil }) == "loading",
	"loading state when isLoading=true and rows=nil"
)
check(
	JobsHelper.resolveBoardState({ isLoading = true, errorText = nil, rows = {} }) == "loading",
	"loading state when isLoading=true and rows={}"
)
check(JobsHelper.resolveBoardState({
	isLoading = true,
	errorText = Strings.t("JOBS_LOAD_ERROR"),
	rows = { { index = 1 } },
}) == "error", "error state takes precedence for Retry card")
check(
	JobsHelper.resolveBoardState({ isLoading = false, errorText = nil, rows = nil }) == "empty",
	"empty state when rows=nil"
)
check(
	JobsHelper.resolveBoardState({ isLoading = false, errorText = nil, rows = {} }) == "empty",
	"empty state when rows={}"
)
check(JobsHelper.resolveBoardState({
	isLoading = false,
	errorText = nil,
	rows = { { index = 1 }, { index = 2 }, { index = 3 } },
}) == "ready", "ready state when 3 rows exist")

-- 3. 3-row daily board covering all row states.
local boardRows = {
	{
		index = 1,
		label = "Strip 10 Appliances",
		target = 10,
		progress = 0,
		claimed = false,
		reward = 250,
	},
	{
		index = 2,
		label = "Haul 10 Crates",
		target = 10,
		progress = 4,
		claimed = false,
		reward = 400,
	},
	{
		index = 3,
		label = "Sell 10 Parts",
		target = 10,
		progress = 10,
		claimed = false,
		reward = 600,
	},
}

-- Row 1: progress=0 -> ratio 0, Claim disabled, Reroll active with 2-step Confirm? -> fire.
local r1 = JobsHelper.buildRowState(boardRows[1], true, nil)
check(r1.ratio == 0, "row 1 progress ratio is 0")
check(r1.progressText == "0 / 10", "row 1 progress text is 0 / 10")
check(not r1.claimState.ready, "row 1 Claim is not ready")
check(r1.claimState.backgroundColor ~= P.GREEN, "row 1 Claim is not green")
check(r1.claimState.backgroundColor == P.DISABLED, "row 1 Claim is disabled color")
check(r1.claimState.label == "In Progress", "row 1 Claim label is In Progress")
check(r1.rerollState.canSwap == true, "row 1 Reroll is active at progress 0")
check(r1.rerollState.label == "Reroll", "row 1 Reroll initial label is Reroll")
check(r1.rerollState.backgroundColor == P.BLUE, "row 1 Reroll initial color is BLUE")

local fire1, armed1 = JobsHelper.stepReroll(r1.rerollState.canSwap, nil, 1)
check(fire1 == false and armed1 == 1, "row 1 reroll tap 1 arms Confirm? without firing")
local r1Armed = JobsHelper.buildRowState(boardRows[1], true, armed1)
check(r1Armed.rerollState.armed == true, "row 1 armed state sets armed=true")
check(r1Armed.rerollState.label == "Confirm?", "row 1 armed label is Confirm?")
check(r1Armed.rerollState.backgroundColor == P.AMBER, "row 1 armed color is AMBER")

local fire2, armed2 = JobsHelper.stepReroll(r1Armed.rerollState.canSwap, armed1, 1)
check(fire2 == true and armed2 == nil, "row 1 reroll tap 2 fires server reroll and clears armed")

-- Row 2: progress=4 -> ratio 0.4, Claim disabled, Reroll disabled (progress > 0).
local r2 = JobsHelper.buildRowState(boardRows[2], true, nil)
check(math.abs(r2.ratio - 0.4) < 1e-6, "row 2 progress ratio is 0.4")
check(r2.progressText == "4 / 10", "row 2 progress text is 4 / 10")
check(not r2.claimState.ready, "row 2 Claim is not ready")
check(r2.claimState.backgroundColor ~= P.GREEN, "row 2 Claim is not green")
check(r2.claimState.backgroundColor == P.DISABLED, "row 2 Claim is disabled color")
check(r2.rerollState.canSwap == false, "row 2 Reroll disabled when progress > 0")
check(r2.rerollState.backgroundColor == P.DISABLED, "row 2 Reroll is disabled color")
local r2Fire, r2Armed = JobsHelper.stepReroll(r2.rerollState.canSwap, nil, 2)
check(r2Fire == false and r2Armed == nil, "row 2 tapping disabled Reroll never arms or fires")

-- Row 3: progress=10 -> ratio 1, Claim READY & GREEN, Reroll disabled.
local r3 = JobsHelper.buildRowState(boardRows[3], true, nil)
check(r3.ratio == 1, "row 3 progress ratio is 1")
check(r3.done == true, "row 3 is done")
check(r3.progressText == "[Done] 10 / 10", "row 3 progress text is [Done] 10 / 10")
check(r3.claimState.ready == true, "row 3 Claim is ready")
check(r3.claimState.label == "Claim", "row 3 Claim label is Claim")
check(r3.claimState.backgroundColor == P.GREEN, "row 3 Claim is green")
check(r3.claimState.autoButtonColor == true, "row 3 Claim autoButtonColor is true")
check(r3.rerollState.canSwap == false, "row 3 Reroll disabled when progress > 0")

-- 4. Claimed row: Claim disabled ("Claimed", not P.GREEN), Reroll disabled.
local claimedRow = {
	index = 3,
	label = "Sell 10 Parts",
	target = 10,
	progress = 10,
	claimed = true,
	reward = 600,
}
local rClaimed = JobsHelper.buildRowState(claimedRow, true, nil)
check(rClaimed.progressText == "[Claimed] 10 / 10", "claimed row shows [Claimed] 10 / 10")
check(not rClaimed.claimState.ready, "claimed row Claim is not ready")
check(rClaimed.claimState.claimed == true, "claimed row marks claimed=true")
check(rClaimed.claimState.label == "Claimed", "claimed row label is Claimed")
check(rClaimed.claimState.backgroundColor ~= P.GREEN, "claimed row Claim is not green")
check(rClaimed.claimState.backgroundColor == P.DISABLED, "claimed row Claim is disabled color")
check(rClaimed.rerollState.canSwap == false, "claimed row Reroll is disabled")

-- 5. canReroll=false locks Reroll even at progress=0.
local rLocked = JobsHelper.buildRowState(boardRows[1], false, nil)
check(rLocked.rerollState.canSwap == false, "canReroll=false locks Reroll at progress=0")
check(rLocked.rerollState.backgroundColor == P.DISABLED, "locked Reroll is disabled color")
local lockedFire, lockedArmed = JobsHelper.stepReroll(rLocked.rerollState.canSwap, nil, 1)
check(lockedFire == false and lockedArmed == nil, "locked Reroll never arms or fires")

-- 6. Static source audit on JobsUi.client.luau.
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
check(type(CLIENT_SOURCES) == "table", "CLIENT_UI_SOURCES injected by test runner")
local jobsUiSrc = CLIENT_SOURCES["JobsUi.client.luau"]
check(type(jobsUiSrc) == "string", "JobsUi.client.luau present in CLIENT_UI_SOURCES")
check(string.find(jobsUiSrc, "JobsHelper", 1, true) ~= nil, "JobsUi uses JobsHelper")
check(string.find(jobsUiSrc, "DailyJobsActive", 1, true) ~= nil, "JobsUi reads DailyJobsActive")
check(
	string.find(jobsUiSrc, 'Strings.t("LOADING")', 1, true) ~= nil,
	'JobsUi uses Strings.t("LOADING")'
)
check(
	string.find(jobsUiSrc, 'Strings.t("RETRY")', 1, true) ~= nil,
	'JobsUi uses Strings.t("RETRY")'
)
check(string.find(jobsUiSrc, "task.delay(", 1, true) ~= nil, "JobsUi uses task.delay(")
check(string.find(jobsUiSrc, "UiKit.enforce", 1, true) ~= nil, "JobsUi calls UiKit.enforce")
check(
	string.find(jobsUiSrc, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
		and string.find(jobsUiSrc, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
		and string.find(jobsUiSrc, "applyTextScale", 1, true) ~= nil,
	"JobsUi wires ShopCardHelper.connectScrollIntoView(list) and live PreferredTextSize scaling"
)
check(
	string.find(jobsUiSrc, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
		and string.find(jobsUiSrc, "backdrop.Selectable = false", 1, true) ~= nil
		and string.find(jobsUiSrc, "backdrop.Visible = frame.Visible", 1, true) ~= nil
		and string.find(jobsUiSrc, "lastExternalFocus", 1, true) ~= nil
		and string.find(jobsUiSrc, "GuiService.SelectedObject = restoreTarget", 1, true) ~= nil
		and string.find(jobsUiSrc, "listPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil,
	"G203: JobsUi wires ModalBackdrop, focus restoration, and 1.4x scroll headroom"
)
check(
	string.find(jobsUiSrc, 'child:IsA("UIPadding")', 1, true) ~= nil
		and string.find(jobsUiSrc, "AutomaticSize.Y", 1, true) ~= nil
		and string.find(jobsUiSrc, '"StatusPill"', 1, true) ~= nil
		and string.find(jobsUiSrc, "pillContrastColor", 1, true) ~= nil,
	"G238: JobsUi preserves UIPadding on clearList, grows cards via AutomaticSize.Y, and shows contrast-checked StatusPill"
)
