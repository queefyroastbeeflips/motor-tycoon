-- Offline layout and overflow tests for ConvoyHelper & ConvoyUi (G38).
-- Verifies UiKit.fit(480, 420) bounds, scrollList >= 8 px clearance above ReceiptFooter/Done (>= 44 px),
-- ScrollingFrame ClipsDescendants, and 1-row vs 6+/8-row overflow at 360x640, 640x360, and 1920x1080.

local load = newServer({}, nil)
local ConvoyHelper = load("ConvoyHelper")

local QA_VIEWPORTS = {
	{ name = "360x640", w = 360, h = 640, wantW = 331.2, wantH = 420 },
	{ name = "640x360", w = 640, h = 360, wantW = 480, wantH = 252 },
	{ name = "1920x1080", w = 1920, h = 1080, wantW = 480, wantH = 420 },
}

-- 1. Verify UiKit.fit(480, 420) panel bounds at all 3 QA viewports.
for _, vp in QA_VIEWPORTS do
	local bounds = ConvoyHelper.fitPanelSize(vp.w, vp.h)
	check(
		math.abs(bounds.width - vp.wantW) < 1e-6,
		string.format("%s panel width %.2f == %.2f", vp.name, bounds.width, vp.wantW)
	)
	check(
		math.abs(bounds.height - vp.wantH) < 1e-6,
		string.format("%s panel height %.2f == %.2f", vp.name, bounds.height, vp.wantH)
	)
	check(
		bounds.width >= ConvoyHelper.PANEL_MIN_W and bounds.width <= ConvoyHelper.PANEL_MAX_W,
		vp.name .. " width within UiKit.fit [260, 480]"
	)
	check(
		bounds.height >= ConvoyHelper.PANEL_MIN_H and bounds.height <= ConvoyHelper.PANEL_MAX_H,
		vp.name .. " height within UiKit.fit [220, 420]"
	)
end

-- 2. Verify live UiKit.fit agrees with ConvoyHelper.fitPanelSize across all 3 viewports.
do
	local fakeCamera = {
		ViewportSize = { X = 1920, Y = 1080 },
		GetPropertyChangedSignal = function()
			return { Connect = function() end }
		end,
	}
	local savedVector2New = (Vector2 :: any).new
	local savedUDim2New = (UDim2 :: any).new
	local savedInstanceNew = Instance.new;
	(Vector2 :: any).new = function(x: number, y: number)
		return { X = x, Y = y }
	end
	(UDim2 :: any).new = function(xs: number, xo: number, ys: number, yo: number)
		return { X = { Scale = xs, Offset = xo }, Y = { Scale = ys, Offset = yo } }
	end
	local constraint = {} :: any
	Instance.new = function(cls: string)
		if cls == "UISizeConstraint" then
			return constraint
		end
		return savedInstanceNew(cls)
	end

	local fakeWorkspace = {
		CurrentCamera = fakeCamera,
		GetPropertyChangedSignal = function()
			return { Connect = function() end }
		end,
	}
	local uiKitLoader = newServer({}, { Workspace = fakeWorkspace })
	local UiKit = uiKitLoader("UiKit")
	local fakePanel: any = {
		Parent = true,
		FindFirstChildOfClass = function(_, cls: string)
			if cls == "UISizeConstraint" then
				return constraint
			end
			return nil
		end,
	}

	for _, vp in QA_VIEWPORTS do
		fakeCamera.ViewportSize = { X = vp.w, Y = vp.h }
		UiKit.fit(fakePanel, ConvoyHelper.PANEL_MAX_W, ConvoyHelper.PANEL_MAX_H)
		local rawW = fakePanel.Size.X.Scale * vp.w + fakePanel.Size.X.Offset
		local rawH = fakePanel.Size.Y.Scale * vp.h + fakePanel.Size.Y.Offset
		local actualW = math.clamp(rawW, constraint.MinSize.X, constraint.MaxSize.X)
		local actualH = math.clamp(rawH, constraint.MinSize.Y, constraint.MaxSize.Y)
		local helperBounds = ConvoyHelper.fitPanelSize(vp.w, vp.h)
		check(
			math.abs(actualW - helperBounds.width) < 1e-6
				and math.abs(actualH - helperBounds.height) < 1e-6,
			vp.name .. " UiKit.fit output matches ConvoyHelper.fitPanelSize"
		)
	end
	(Vector2 :: any).new = savedVector2New;
	(UDim2 :: any).new = savedUDim2New
	Instance.new = savedInstanceNew
end

-- 3. Verify open-order view and receipt view (1, 6, and 8 rows) across all 3 QA viewports.
for _, vp in QA_VIEWPORTS do
	-- Open-order view: 1 row and 8 rows
	for _, rowCount in { 1, 8 } do
		local orderLayout = ConvoyHelper.computeLayout("order", vp.w, vp.h, rowCount)
		check(
			orderLayout.withinBounds,
			string.format("%s order (%d rows) within bounds", vp.name, rowCount)
		)
		check(
			orderLayout.scrollListTop == 134,
			vp.name .. " order scrollListTop == 134 (8 px below 76 px summaryCard)"
		)
		check(
			orderLayout.gap >= 8,
			string.format("%s order gap (%d) >= 8 px", vp.name, orderLayout.gap)
		)
		check(
			orderLayout.scrollListBottom <= orderLayout.footerTop - 8,
			vp.name .. " order scrollList stays >= 8 px above footerLabel"
		)
		check(orderLayout.clipsDescendants, vp.name .. " order scrollList clips descendants")
		if rowCount == 1 then
			check(
				not orderLayout.overflows,
				vp.name .. " order 1 row fits inside scrollList without overflow"
			)
		else
			check(
				orderLayout.overflows and orderLayout.overflowPx > 0,
				vp.name .. " order 8 rows overflows into scrolling"
			)
		end
	end

	-- Receipt view: 1 row, 6 rows, and 8 rows
	local r1 = ConvoyHelper.computeLayout("receipt", vp.w, vp.h, 1)
	local r6 = ConvoyHelper.computeLayout("receipt", vp.w, vp.h, 6)
	local r8 = ConvoyHelper.computeLayout("receipt", vp.w, vp.h, 8)

	for _, r in { r1, r6, r8 } do
		check(
			r.withinBounds,
			string.format("%s receipt (%d rows) within bounds", vp.name, r.rowCount)
		)
		check(
			r.scrollListTop == 98,
			vp.name .. " receipt scrollListTop == 98 (8 px below 40 px summaryCard)"
		)
		check(
			r.footerTop == r.panelHeight - 56 and r.footerHeight == 48,
			vp.name .. " ReceiptFooter sits at panelHeight - 56 with 48 px height"
		)
		check(
			r.footerBottom <= r.panelHeight,
			vp.name .. " ReceiptFooter bottom stays inside panel"
		)
		local actualGap = r.footerTop - (r.scrollListTop + r.scrollListHeight)
		check(
			actualGap >= 8 and r.gap == actualGap,
			string.format("%s receipt (%d rows) gap (%d) >= 8 px", vp.name, r.rowCount, actualGap)
		)
		check(
			r.doneVisible and r.doneHeight >= 44 and r.doneWidth >= 44,
			string.format("%s Done button %dx%d >= 44 px", vp.name, r.doneWidth, r.doneHeight)
		)
		check(
			r.doneTopInPanel >= r.footerTop and r.doneBottomInPanel <= r.footerBottom,
			vp.name .. " Done button fits inside ReceiptFooter bounds"
		)
		check(
			r.scrollListBottom < r.doneTopInPanel,
			vp.name .. " scrollList never overlaps Done button"
		)
		check(r.clipsDescendants, vp.name .. " receipt scrollList sets ClipsDescendants")
	end

	-- Exact expected scrollListHeight & overflow checks per viewport
	local wantScrollH = if vp.h < 500 then 90 else 258
	check(
		r1.scrollListHeight == wantScrollH and r8.scrollListHeight == wantScrollH,
		string.format("%s receipt scrollListHeight == %d", vp.name, wantScrollH)
	)
	check(
		r1.contentHeight == 68 and not r1.overflows and r1.overflowPx == 0,
		vp.name .. " receipt 1 row (68 px) fits without scrolling overflow"
	)
	check(
		r6.contentHeight == 288 and r6.overflows and r6.overflowPx == 288 - wantScrollH,
		vp.name .. " receipt 6 rows (288 px) overflows cleanly for scrolling"
	)
	check(
		r8.contentHeight == 376 and r8.overflows and r8.overflowPx == 376 - wantScrollH,
		vp.name .. " receipt 8 rows (376 px) overflows cleanly for scrolling"
	)
end

-- 4. Edge cases: empty receipt/order, minimum UiKit panel height (220 px), and invalid inputs.
local emptyReceipt = ConvoyHelper.computeLayout("receipt", 640, 360, 0)
check(
	emptyReceipt.withinBounds and emptyReceipt.contentHeight == 44 and not emptyReceipt.overflows,
	"empty receipt fits cleanly without overflow"
)

local minPanel = ConvoyHelper.computeForPanelSize("receipt", 260, 220, 8)
check(
	minPanel.withinBounds
		and minPanel.scrollListHeight == 58
		and minPanel.gap == 8
		and minPanel.doneHeight == 44
		and minPanel.overflows,
	"minimum 260x220 panel preserves 8 px gap, 44 px Done, and scrolling"
)

local badInputs = ConvoyHelper.computeLayout("receipt", -10, 0 / 0, -5)
check(
	badInputs.withinBounds and badInputs.rowCount == 0 and badInputs.gap >= 8,
	"non-positive/NaN inputs sanitize safely"
)

-- 5. Verify ConvoyUi.client.luau wires ConvoyHelper, ClipsDescendants, CanvasPosition reset, and resize updates.
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES

if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["ConvoyUi.client.luau"]
	check(src ~= nil, "ConvoyUi.client.luau source present")
	check(
		string.find(src, "ConvoyHelper", 1, true) ~= nil,
		"ConvoyUi.client.luau requires ConvoyHelper"
	)
	check(
		string.find(src, "applyPanelLayout", 1, true) ~= nil,
		"ConvoyUi.client.luau applies ConvoyHelper layout on render and resize"
	)
	check(
		string.find(src, "ClipsDescendants", 1, true) ~= nil,
		"ConvoyUi.client.luau enforces ScrollingFrame.ClipsDescendants"
	)
	check(
		string.find(src, "CanvasPosition = Vector2.zero", 1, true) ~= nil,
		"ConvoyUi.client.luau resets CanvasPosition when switching/re-rendering views"
	)
	check(
		string.find(src, 'GetPropertyChangedSignal("ViewportSize")', 1, true) ~= nil
			and string.find(src, 'GetPropertyChangedSignal("AbsoluteSize")', 1, true) ~= nil,
		"ConvoyUi.client.luau updates layout on ViewportSize and panel AbsoluteSize changes"
	)

	-- 6. G97: Gamepad focus-trap, ModalBackdrop, B-dismiss, >= 44 px touch targets, >= 14 px body text, & live palette.
	check(
		string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
			and string.find(src, "backdrop.Active = true", 1, true) ~= nil
			and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
			and string.find(src, "backdrop.ZIndex = 4", 1, true) ~= nil
			and string.find(src, "panel.ZIndex = 5", 1, true) ~= nil
			and string.find(src, "backdrop.Visible = panel.Visible", 1, true) ~= nil,
		"ConvoyUi mounts non-selectable ModalBackdrop synced with panel.Visible behind panel"
	)
	check(
		string.find(src, "UiKit.closeOnB(panel)", 1, true) ~= nil
			and string.find(src, "UiKit.focusOnOpen(panel", 1, true) ~= nil
			and string.find(src, "UiKit.enforce(gui)", 1, true) ~= nil,
		"ConvoyUi wires UiKit.closeOnB, UiKit.focusOnOpen, and UiKit.enforce"
	)
	check(
		string.find(src, "updateModalFocusLinks", 1, true) ~= nil
			and string.find(src, "closeButton.NextSelectionUp = closeButton", 1, true) ~= nil
			and string.find(src, "closeButton.NextSelectionDown = doneButton", 1, true) ~= nil
			and string.find(src, "doneButton.NextSelectionUp = closeButton", 1, true) ~= nil
			and string.find(src, "doneButton.NextSelectionDown = doneButton", 1, true) ~= nil,
		"ConvoyUi traps D-pad navigation between closeButton and doneButton"
	)
	check(
		string.find(src, "scrollList.Selectable = false", 1, true) ~= nil
			and string.find(src, "summaryCard.Selectable = false", 1, true) ~= nil
			and string.find(src, "row.Selectable = false", 1, true) ~= nil
			and string.find(src, "header.Selectable = false", 1, true) ~= nil,
		"ConvoyUi marks scrollList, summaryCard, header, and rows Selectable = false"
	)
	check(
		string.find(src, "hudChip.Size = UDim2.fromOffset(148, 46)", 1, true) ~= nil
			and string.find(src, "hudChip.Size = UDim2.fromOffset(172, 48)", 1, true) ~= nil
			and string.find(src, "UDim2.fromOffset(44, 44)", 1, true) ~= nil
			and string.find(src, "UDim2.fromOffset(180, 44)", 1, true) ~= nil,
		"ConvoyUi interactive buttons meet >= 44 px touch targets"
	)
	check(
		string.find(src, "scaledSize(15)", 1, true) ~= nil
			and string.find(src, "14,\n\tEnum.Font.GothamMedium,\n\tUiKit.PALETTE.MUTED", 1, true) ~= nil
			and string.find(
					src,
					"14,\n\t\tif isYou then Enum.Font.GothamBold else Enum.Font.GothamMedium",
					1,
					true
				)
				~= nil,
		"ConvoyUi primary body, summary, footer, and receipt row text >= 14 px"
	)
	check(
		string.find(src, "UiKit.onPaletteChanged", 1, true) ~= nil
			and string.find(src, "local function applyPalette()", 1, true) ~= nil
			and string.find(src, "local P = UiKit.PALETTE", 1, true) == nil
			and string.find(src, "local WHITE = P.TEXT", 1, true) == nil
			and string.find(src, "local DARK = P.INK", 1, true) == nil,
		"ConvoyUi removes stale color caches and hooks UiKit.onPaletteChanged"
	)

	-- 7. G141: ConvoyUi Strings.t completeness & HUD chip focus restoration on close.
	check(
		string.find(src, 'Strings.t("CONVOY_COL_CONTRIBUTOR")', 1, true) ~= nil
			and string.find(src, 'Strings.t("CONVOY_LEFT_EARLY_TAG")', 1, true) ~= nil
			and string.find(src, '"CONVOY_TIME_DRIVERS_FMT"', 1, true) ~= nil
			and string.find(src, '"CONVOY_LOADED_FOOTER_FMT"', 1, true) ~= nil
			and string.find(src, "Strings.fmt", 1, true) ~= nil,
		"ConvoyUi sources receipt headers, tags, timer, and footer from Strings"
	)
	check(
		string.find(src, "GuiService.SelectedObject = hudChip", 1, true) ~= nil,
		"ConvoyUi restores gamepad focus back to hudChip when panel closes"
	)

	-- 8. G159: PreferredTextSize live resize & ShopCardHelper.connectScrollIntoView audit.
	check(
		string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(src, "applyTextScale", 1, true) ~= nil
			and string.find(src, "ShopCardHelper.connectScrollIntoView(scrollList", 1, true)
				~= nil,
		"ConvoyUi wires PreferredTextSize live resize and scrollList connectScrollIntoView"
	)

	-- 9. G181: No MIN_READABLE_TEXT, initPal, or sub-14 text floors anywhere in ConvoyUi.
	check(
		string.find(src, "MIN_READABLE_TEXT", 1, true) == nil
			and string.find(src, "initPal", 1, true) == nil
			and string.find(src, "scaledSize(11)", 1, true) == nil
			and string.find(src, "scaledSize(12)", 1, true) == nil
			and string.find(src, "MIN_BODY_TEXT", 1, true) ~= nil,
		"G181: ConvoyUi removes sub-14 text sizes and enforces UiKit.MIN_BODY_TEXT"
	)
	check(
		string.find(src, "lastExternalFocus", 1, true) ~= nil
			and string.find(src, "scrollPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil,
		"G204: ConvoyUi captures lastExternalFocus fallback and adds 12 px scroll bottom headroom"
	)
	check(
		string.find(src, "isObjectVisible", 1, true) ~= nil
			and string.find(src, "colName.TextWrapped = true", 1, true) ~= nil
			and string.find(src, "TextTruncate.AtEnd", 1, true) ~= nil,
		"G237: ConvoyUi wraps long item/driver text at 1.4x and checks ancestor visibility on focus restore"
	)
end
