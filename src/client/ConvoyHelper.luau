--!strict
-- Pure responsive layout and scrolling-overflow math for ConvoyUi (G38).
-- Mirrors UiKit.fit(480, 420) bounds and enforces >= 8 px clearance between scrollList
-- and ReceiptFooter / Done (44 px) across 360x640, 640x360, and 1920x1080 viewports.

local ConvoyHelper = {}

export type ViewMode = "order" | "receipt"

export type PanelBounds = {
	viewportWidth: number,
	viewportHeight: number,
	width: number,
	height: number,
	minWidth: number,
	minHeight: number,
	maxWidth: number,
	maxHeight: number,
}

export type ConvoyLayout = {
	mode: ViewMode,
	viewportWidth: number,
	viewportHeight: number,
	panelWidth: number,
	panelHeight: number,
	sidePadding: number,
	titleTop: number,
	titleHeight: number,
	closeButtonSize: number,
	summaryTop: number,
	summaryHeight: number,
	summaryBottom: number,
	scrollListTop: number,
	scrollListWidth: number,
	scrollListHeight: number,
	scrollListBottom: number,
	scrollListBottomTrim: number,
	footerTop: number,
	footerHeight: number,
	footerBottomPad: number,
	footerBottom: number,
	gap: number,
	doneVisible: boolean,
	doneWidth: number,
	doneHeight: number,
	doneTopInFooter: number,
	doneTopInPanel: number,
	doneBottomInPanel: number,
	rowCount: number,
	contentHeight: number,
	overflows: boolean,
	overflowPx: number,
	clipsDescendants: boolean,
	withinBounds: boolean,
}

ConvoyHelper.PANEL_MAX_W = 480
ConvoyHelper.PANEL_MAX_H = 420
ConvoyHelper.PANEL_MIN_W = 260
ConvoyHelper.PANEL_MIN_H = 220

ConvoyHelper.SIDE_PADDING = 10
ConvoyHelper.MIN_GAP = 8
ConvoyHelper.MIN_TOUCH_TARGET = 44

ConvoyHelper.TITLE_TOP = 4
ConvoyHelper.TITLE_HEIGHT = 40
ConvoyHelper.CLOSE_BUTTON_SIZE = 44

ConvoyHelper.SUMMARY_TOP = 50
ConvoyHelper.ORDER_SUMMARY_HEIGHT = 76
ConvoyHelper.RECEIPT_SUMMARY_HEIGHT = 40

ConvoyHelper.ORDER_FOOTER_HEIGHT = 28
ConvoyHelper.ORDER_FOOTER_BOTTOM_PAD = 6

ConvoyHelper.RECEIPT_FOOTER_HEIGHT = 48
ConvoyHelper.RECEIPT_FOOTER_BOTTOM_PAD = 8

ConvoyHelper.DONE_BUTTON_WIDTH = 180
ConvoyHelper.DONE_BUTTON_HEIGHT = 44

ConvoyHelper.LIST_PADDING = 6
ConvoyHelper.EMPTY_ROW_HEIGHT = 44
ConvoyHelper.ORDER_ROW_HEIGHT = 62
ConvoyHelper.RECEIPT_HEADER_HEIGHT = 24
ConvoyHelper.RECEIPT_ROW_HEIGHT = 38

local function finitePositive(value: number?, fallback: number): number
	if typeof(value) == "number" and value == value and value > 0 and value < math.huge then
		return value
	end
	return fallback
end

local function sanitizeRowCount(rowCount: number?): number
	if
		typeof(rowCount) == "number"
		and rowCount == rowCount
		and rowCount >= 0
		and rowCount < math.huge
	then
		return math.floor(rowCount)
	end
	return 0
end

-- Computes panel dimensions matching UiKit.fit(panel, maxW, maxH) across phone, narrow, and desktop viewports.
function ConvoyHelper.fitPanelSize(
	viewportWidth: number,
	viewportHeight: number,
	maxW: number?,
	maxH: number?
): PanelBounds
	local vw = finitePositive(viewportWidth, 1920)
	local vh = finitePositive(viewportHeight, 1080)
	local capW = math.max(ConvoyHelper.PANEL_MIN_W, finitePositive(maxW, ConvoyHelper.PANEL_MAX_W))
	local capH = math.max(ConvoyHelper.PANEL_MIN_H, finitePositive(maxH, ConvoyHelper.PANEL_MAX_H))

	local rawW: number
	local rawH: number
	if vh < 500 then
		-- Matches UiKit.applyFitLayout short-screen rule (e.g. 640x360).
		rawW = 0.92 * vw
		rawH = vh - 108
	elseif vw < 1530 then
		-- Matches UiKit.applyFitLayout narrow/portrait rule (e.g. 360x640).
		rawW = 0.92 * vw
		rawH = vh - 198
	else
		-- Matches UiKit.applyFitLayout desktop rule (e.g. 1920x1080).
		rawW = 0.92 * vw
		rawH = 0.8 * vh - 24
	end

	return {
		viewportWidth = vw,
		viewportHeight = vh,
		width = math.clamp(rawW, ConvoyHelper.PANEL_MIN_W, capW),
		height = math.clamp(rawH, ConvoyHelper.PANEL_MIN_H, capH),
		minWidth = ConvoyHelper.PANEL_MIN_W,
		minHeight = ConvoyHelper.PANEL_MIN_H,
		maxWidth = capW,
		maxHeight = capH,
	}
end

-- Computes total vertical content height inside scrollList for order lines or receipt rows.
function ConvoyHelper.contentHeightFor(mode: ViewMode, rowCount: number): number
	local count = sanitizeRowCount(rowCount)
	if count == 0 then
		return ConvoyHelper.EMPTY_ROW_HEIGHT
	end
	if mode == "receipt" then
		return ConvoyHelper.RECEIPT_HEADER_HEIGHT
			+ count * ConvoyHelper.RECEIPT_ROW_HEIGHT
			+ count * ConvoyHelper.LIST_PADDING
	end
	return count * ConvoyHelper.ORDER_ROW_HEIGHT + (count - 1) * ConvoyHelper.LIST_PADDING
end

-- Computes exact interior bounds for an already-constrained panel width and height.
function ConvoyHelper.computeForPanelSize(
	mode: ViewMode,
	panelWidth: number,
	panelHeight: number,
	rowCount: number?,
	viewportWidth: number?,
	viewportHeight: number?
): ConvoyLayout
	local resolvedMode: ViewMode = if mode == "receipt" then "receipt" else "order"
	local safeW = math.clamp(
		finitePositive(panelWidth, ConvoyHelper.PANEL_MAX_W),
		ConvoyHelper.PANEL_MIN_W,
		ConvoyHelper.PANEL_MAX_W
	)
	local safeH = math.clamp(
		finitePositive(panelHeight, ConvoyHelper.PANEL_MAX_H),
		ConvoyHelper.PANEL_MIN_H,
		ConvoyHelper.PANEL_MAX_H
	)
	local vw = finitePositive(viewportWidth, safeW)
	local vh = finitePositive(viewportHeight, safeH)

	local pad = ConvoyHelper.SIDE_PADDING
	local summaryTop = ConvoyHelper.SUMMARY_TOP
	local summaryHeight = if resolvedMode == "receipt"
		then ConvoyHelper.RECEIPT_SUMMARY_HEIGHT
		else ConvoyHelper.ORDER_SUMMARY_HEIGHT
	local summaryBottom = summaryTop + summaryHeight

	local scrollListTop = summaryBottom + ConvoyHelper.MIN_GAP
	local footerHeight = if resolvedMode == "receipt"
		then ConvoyHelper.RECEIPT_FOOTER_HEIGHT
		else ConvoyHelper.ORDER_FOOTER_HEIGHT
	local footerBottomPad = if resolvedMode == "receipt"
		then ConvoyHelper.RECEIPT_FOOTER_BOTTOM_PAD
		else ConvoyHelper.ORDER_FOOTER_BOTTOM_PAD

	local footerBottom = safeH - footerBottomPad
	local footerTop = footerBottom - footerHeight
	local scrollListBottomTrim = scrollListTop
		+ footerHeight
		+ footerBottomPad
		+ ConvoyHelper.MIN_GAP
	local scrollListHeight = math.max(0, safeH - scrollListBottomTrim)
	local scrollListWidth = math.max(0, safeW - pad * 2)
	local scrollListBottom = scrollListTop + scrollListHeight
	local gap = footerTop - scrollListBottom

	local maxBtnW = math.max(ConvoyHelper.MIN_TOUCH_TARGET, safeW - pad * 2)
	local doneWidth = math.min(ConvoyHelper.DONE_BUTTON_WIDTH, maxBtnW)
	local doneHeight = ConvoyHelper.DONE_BUTTON_HEIGHT
	local doneTopInFooter = math.floor((footerHeight - doneHeight) / 2)
	local doneTopInPanel = footerTop + doneTopInFooter
	local doneBottomInPanel = doneTopInPanel + doneHeight

	local rows = sanitizeRowCount(rowCount)
	local contentHeight = ConvoyHelper.contentHeightFor(resolvedMode, rows)
	local overflowPx = math.max(0, contentHeight - scrollListHeight)
	local overflows = contentHeight > scrollListHeight

	local doneOk = if resolvedMode == "receipt"
		then doneHeight >= ConvoyHelper.MIN_TOUCH_TARGET
			and doneWidth >= ConvoyHelper.MIN_TOUCH_TARGET
			and doneWidth <= scrollListWidth
			and doneTopInPanel >= footerTop
			and doneBottomInPanel <= footerBottom
		else true

	local withinBounds = safeW >= ConvoyHelper.PANEL_MIN_W
		and safeW <= ConvoyHelper.PANEL_MAX_W
		and safeH >= ConvoyHelper.PANEL_MIN_H
		and safeH <= ConvoyHelper.PANEL_MAX_H
		and scrollListTop >= summaryBottom + ConvoyHelper.MIN_GAP
		and scrollListWidth > 0
		and scrollListHeight > 0
		and gap >= ConvoyHelper.MIN_GAP
		and footerBottom <= safeH
		and doneOk

	return {
		mode = resolvedMode,
		viewportWidth = vw,
		viewportHeight = vh,
		panelWidth = safeW,
		panelHeight = safeH,
		sidePadding = pad,
		titleTop = ConvoyHelper.TITLE_TOP,
		titleHeight = ConvoyHelper.TITLE_HEIGHT,
		closeButtonSize = ConvoyHelper.CLOSE_BUTTON_SIZE,
		summaryTop = summaryTop,
		summaryHeight = summaryHeight,
		summaryBottom = summaryBottom,
		scrollListTop = scrollListTop,
		scrollListWidth = scrollListWidth,
		scrollListHeight = scrollListHeight,
		scrollListBottom = scrollListBottom,
		scrollListBottomTrim = scrollListBottomTrim,
		footerTop = footerTop,
		footerHeight = footerHeight,
		footerBottomPad = footerBottomPad,
		footerBottom = footerBottom,
		gap = gap,
		doneVisible = resolvedMode == "receipt",
		doneWidth = doneWidth,
		doneHeight = doneHeight,
		doneTopInFooter = doneTopInFooter,
		doneTopInPanel = doneTopInPanel,
		doneBottomInPanel = doneBottomInPanel,
		rowCount = rows,
		contentHeight = contentHeight,
		overflows = overflows,
		overflowPx = overflowPx,
		clipsDescendants = true,
		withinBounds = withinBounds,
	}
end

-- Computes responsive ConvoyUi panel and interior layout metrics for a viewport size.
function ConvoyHelper.computeLayout(
	mode: ViewMode,
	viewportWidth: number,
	viewportHeight: number,
	rowCount: number?
): ConvoyLayout
	local bounds = ConvoyHelper.fitPanelSize(viewportWidth, viewportHeight)
	return ConvoyHelper.computeForPanelSize(
		mode,
		bounds.width,
		bounds.height,
		rowCount,
		bounds.viewportWidth,
		bounds.viewportHeight
	)
end

return ConvoyHelper
