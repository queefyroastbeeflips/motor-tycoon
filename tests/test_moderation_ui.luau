-- Offline unit tests for ModerationUiHelper and ReportMenu UI contracts (G60).
local load = newServer({}, nil)
local Helper = load("ModerationUiHelper")

-- 1. BlockedIds attribute parsing
do
	local empty = Helper.parseBlockedIds(nil)
	check(next(empty) == nil, "nil BlockedIds yields empty set")
	check(next(Helper.parseBlockedIds("")) == nil, "empty string BlockedIds yields empty set")

	local single = Helper.parseBlockedIds("42")
	check(single[42] == true and single[43] == nil, "single BlockedId parsed")

	local multi = Helper.parseBlockedIds(" 12, 0, abc, 99, 1005 ")
	check(
		multi[12] == true and multi[99] == true and multi[1005] == true and multi[0] == nil,
		"multi BlockedIds parsed and zero/garbage ignored"
	)
end

-- 2. Local client-side mute state
do
	local mute = Helper.newMuteState()
	check(Helper.isMuted(mute, 10) == false, "player unmuted by default")
	check(Helper.toggleMute(mute, 10) == true and Helper.isMuted(mute, 10) == true, "toggleMute on")
	check(
		Helper.toggleMute(mute, 10) == false and Helper.isMuted(mute, 10) == false,
		"toggleMute off"
	)
	check(
		Helper.setMuted(mute, 25, true) == true and Helper.isMuted(mute, 25) == true,
		"setMuted on"
	)
	check(
		Helper.setMuted(mute, 25, false) == false and Helper.isMuted(mute, 25) == false,
		"setMuted off"
	)
	check(
		Helper.setMuted(mute, -5, true) == false and Helper.isMuted(mute, -5) == false,
		"negative userId ignored"
	)
	check(
		Helper.setMuted(mute, "bad" :: any, true) == false and Helper.isMuted(mute, "bad") == false,
		"non-number userId ignored"
	)
end

-- 3. TextChatService mute filtering & headless safety
do
	local mute = Helper.newMuteState()
	Helper.setMuted(mute, 55, true)

	check(
		Helper.shouldSuppressMessage(mute, { TextSource = { UserId = 55 } }) == true,
		"muted speaker message suppressed"
	)
	check(
		Helper.shouldSuppressMessage(mute, { TextSource = { UserId = 88 } }) == false,
		"unmuted speaker message allowed"
	)
	check(Helper.shouldSuppressMessage(mute, nil) == false, "nil message safe")

	local sourceMuted = { ClassName = "TextSource", UserId = 55, CanSend = true }
	local sourceOpen = { ClassName = "TextSource", UserId = 88, CanSend = true }
	local addedHandlers: { (any) -> () } = {}
	local channels = {
		GetDescendants = function()
			return { sourceMuted, sourceOpen }
		end,
		DescendantAdded = {
			Connect = function(_self: any, fn: (any) -> ())
				table.insert(addedHandlers, fn)
			end,
		},
	}
	local prevCalls = 0
	local mockTextChat = {
		TextChannels = channels,
		FindFirstChild = function(_self: any, name: string)
			return if name == "TextChannels" then channels else nil
		end,
		OnIncomingMessage = function(msg: any)
			prevCalls += 1
			return { tag = "prev", userId = msg.TextSource.UserId }
		end,
	}

	local hooked = Helper.installTextChatHook(mute, mockTextChat, function()
		return { Text = "orig", PrefixText = "orig:" }
	end)
	check(hooked == true, "installTextChatHook succeeds on mock TextChatService")
	check(
		sourceMuted.CanSend == false and sourceOpen.CanSend == true,
		"syncTextChatSources sets CanSend=false only for muted users"
	)

	local mutedRes = mockTextChat.OnIncomingMessage({ TextSource = { UserId = 55 } })
	check(
		mutedRes ~= nil and mutedRes.Text == "" and mutedRes.PrefixText == "" and prevCalls == 0,
		"OnIncomingMessage blanks text for muted sender without calling prevHook"
	)

	local openRes = mockTextChat.OnIncomingMessage({ TextSource = { UserId = 88 } })
	check(
		openRes ~= nil and openRes.tag == "prev" and openRes.userId == 88 and prevCalls == 1,
		"OnIncomingMessage delegates unmuted sender to previous hook"
	)

	-- Newly joined TextSource for muted user gets CanSend=false automatically
	local lateSource = { ClassName = "TextSource", UserId = 55, CanSend = true }
	check(#addedHandlers == 1, "DescendantAdded watcher connected")
	addedHandlers[1](lateSource)
	check(lateSource.CanSend == false, "late TextSource for muted user receives CanSend=false")

	-- Unmuting updates CanSend back to true
	Helper.setMuted(mute, 55, false)
	local count = Helper.syncTextChatSources(mute, mockTextChat)
	check(count == 2 and sourceMuted.CanSend == true, "unmuting restores CanSend=true")

	-- Headless / broken TextChatService never errors
	local brokenSvc = setmetatable({}, {
		__index = function()
			error("headless TextChatService disabled")
		end,
	})
	check(
		Helper.installTextChatHook(mute, brokenSvc) == false,
		"broken TextChatService safely returns false"
	)
	check(
		Helper.syncTextChatSources(mute, brokenSvc) == 0,
		"broken syncTextChatSources safely returns 0"
	)
end

-- 4. 2-step confirmation state machine (Report & Block)
do
	local state = Helper.newConfirmState()
	check(state.pendingMode == nil, "initial confirmState has nil pendingMode")

	-- 1-click safety: cannot confirm report or block from idle
	local okEarlyRep = Helper.confirmReport(state, "scam")
	local okEarlyBlk = Helper.confirmBlock(state)
	check(okEarlyRep == false and okEarlyBlk == false, "cannot confirm from idle state")

	-- Report 2-step flow
	Helper.beginReport(state, 101, "Alex")
	check(
		state.pendingMode == "report" and state.targetUserId == 101 and state.targetName == "Alex",
		"beginReport enters report pendingMode"
	)
	check(Helper.confirmBlock(state) == false, "confirmBlock rejected during report mode")
	check(
		Helper.confirmReport(state, "bogus") == false and state.pendingMode == "report",
		"invalid reason rejected without clearing pendingMode"
	)
	local repOk, repUid, repReason = Helper.confirmReport(state, "griefing")
	check(
		repOk == true and repUid == 101 and repReason == "griefing",
		"confirmReport succeeds with valid reason"
	)
	check(
		state.pendingMode == nil and state.targetUserId == nil,
		"confirmReport clears state after confirm"
	)
	check(Helper.confirmReport(state, "griefing") == false, "cannot double-confirm report")

	-- Block 2-step flow
	Helper.beginBlock(state, 202, "Sam")
	check(
		state.pendingMode == "block" and state.targetUserId == 202 and state.targetName == "Sam",
		"beginBlock enters block pendingMode"
	)
	check(Helper.confirmReport(state, "scam") == false, "confirmReport rejected during block mode")
	local blkOk, blkUid = Helper.confirmBlock(state)
	check(blkOk == true and blkUid == 202, "confirmBlock succeeds in block mode")
	check(state.pendingMode == nil, "confirmBlock clears state after confirm")

	-- Cancel flow
	Helper.beginBlock(state, 303, "Pat")
	Helper.cancelConfirm(state)
	check(
		state.pendingMode == nil and state.targetUserId == nil and state.targetName == nil,
		"cancelConfirm resets all fields"
	)
end

-- 5. Status banner text formatting
do
	local Strings = load("Strings")
	check(
		Helper.statusMessage("reported", "Alex")
			== Strings.fmt("REPORT_STATUS_REPORTED_FMT", "Alex"),
		"reported status text"
	)
	check(
		Helper.statusMessage("muted", "Alex") == Strings.fmt("REPORT_STATUS_MUTED_FMT", "Alex"),
		"muted status text"
	)
	check(
		Helper.statusMessage("unmuted", "Alex") == Strings.fmt("REPORT_STATUS_UNMUTED_FMT", "Alex"),
		"unmuted status text"
	)
	check(
		Helper.statusMessage("blocked", "Alex") == Strings.fmt("REPORT_STATUS_BLOCKED_FMT", "Alex"),
		"blocked status text"
	)
	check(
		Helper.statusMessage("unblocked", "Alex")
			== Strings.fmt("REPORT_STATUS_UNBLOCKED_FMT", "Alex"),
		"unblocked status text"
	)
	check(
		string.find(Helper.statusMessage("reported", "Alex"), "Alex", 1, true) ~= nil,
		"status text includes player name"
	)
end

-- 6. Player row layout (>= 44 px buttons, no overlap on phone or desktop)
do
	local function rectsOverlap(a: any, b: any): boolean
		return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
	end

	for _, width in { 295, 307, 360, 426 } do
		local rl = Helper.rowLayout(width)
		local btns = { rl.report, rl.mute, rl.block }
		for i, btn in btns do
			check(
				btn.w >= 44 and btn.h >= 44,
				string.format("width %d btn#%d >= 44x44 (%dx%d)", width, i, btn.w, btn.h)
			)
			check(
				btn.x >= 0 and btn.x + btn.w <= rl.rowWidth and btn.y + btn.h <= rl.rowHeight,
				string.format("width %d btn#%d fits inside row", width, i)
			)
		end
		check(not rectsOverlap(rl.report, rl.mute), "report and mute do not overlap at " .. width)
		check(not rectsOverlap(rl.mute, rl.block), "mute and block do not overlap at " .. width)
		check(not rectsOverlap(rl.report, rl.block), "report and block do not overlap at " .. width)
	end
	check(Helper.rowLayout(300).stacked == true, "narrow phone row uses stacked layout")
	check(Helper.rowLayout(420).stacked == false, "desktop row uses inline layout")
end

-- 7. Phone-safe ReportOpen positioning (clear of Jump, Sprint, Lights, Horn, Minimap, CarryHud)
do
	local function toRect(pos: any, vw: number, vh: number)
		local left = pos.scaleX * vw + pos.offsetX - pos.anchorX * pos.width
		local top = pos.scaleY * vh + pos.offsetY - pos.anchorY * pos.height
		return { x = left, y = top, w = pos.width, h = pos.height }
	end
	local function overlap(a: any, b: any): boolean
		return a.x < b.x + b.w and a.x + a.w > b.x and a.y < b.y + b.h and a.y + a.h > b.y
	end

	local portrait = Helper.openerLayout(360, 640, true)
	check(portrait.mode == "phone_portrait", "360x640 touch selects phone_portrait")
	local pRect = toRect(portrait, 360, 640)
	local pLights = { x = 360 - 94, y = 640 - 274, w = 64, h = 44 }
	local pSprint = { x = 360 - 94, y = 640 - 234, w = 64, h = 64 }
	local pJump = { x = 360 - 120, y = 640 - 150, w = 110, h = 130 }
	local pMinimap = { x = 360 - 14 - 120, y = 14, w = 120, h = 120 }
	local pCarry = { x = 0.2 * 360, y = 640 - 110, w = 0.6 * 360, h = 46 }
	for label, obstacle in
		{
			Lights = pLights,
			Sprint = pSprint,
			Jump = pJump,
			Minimap = pMinimap,
			CarryHud = pCarry,
		}
	do
		check(not overlap(pRect, obstacle), "phone_portrait opener clear of " .. label)
	end

	local landscape = Helper.openerLayout(640, 360, true)
	check(landscape.mode == "phone_landscape", "640x360 touch selects phone_landscape")
	local lRect = toRect(landscape, 640, 360)
	local lLights = { x = 640 - 94, y = 360 - 274, w = 64, h = 44 }
	local lHorn = { x = 640 - 164, y = 360 - 274, w = 64, h = 44 }
	local lSprint = { x = 640 - 94, y = 360 - 234, w = 64, h = 64 }
	local lMinimap = { x = 640 - 14 - 100, y = 14, w = 100, h = 100 }
	local lCarry = { x = 0.2 * 640, y = 360 - 110, w = 0.6 * 640, h = 46 }
	for label, obstacle in
		{
			Lights = lLights,
			Horn = lHorn,
			Sprint = lSprint,
			Minimap = lMinimap,
			CarryHud = lCarry,
		}
	do
		check(not overlap(lRect, obstacle), "phone_landscape opener clear of " .. label)
	end

	local desktop = Helper.openerLayout(1920, 1080, false)
	check(desktop.mode == "desktop", "1920x1080 non-touch selects desktop")
end

-- 8. ReportMenu source contract checks
local CLIENT_SOURCES = (getfenv and getfenv(1).CLIENT_UI_SOURCES)
	or _G.CLIENT_UI_SOURCES
	or CLIENT_UI_SOURCES
if type(CLIENT_SOURCES) == "table" then
	local src = CLIENT_SOURCES["ReportMenu.client.luau"]
	check(src ~= nil, "ReportMenu.client.luau present")
	check(
		string.find(src, "ModerationUiHelper", 1, true) ~= nil,
		"ReportMenu uses ModerationUiHelper"
	)
	check(string.find(src, "Motion.tween", 1, true) ~= nil, "ReportMenu uses Motion.tween")
	check(
		string.find(src, "TweenService", 1, true) == nil,
		"ReportMenu never touches TweenService directly"
	)
	check(
		string.find(src, 'GetPropertyChangedSignal("PreferredTextSize")', 1, true) ~= nil
			and string.find(src, "ShopCardHelper.connectScrollIntoView(list", 1, true) ~= nil
			and string.find(src, "rowLayout(currentRowWidth(), UiKit.textScale())", 1, true)
				~= nil,
		"G151: ReportMenu connects PreferredTextSize live scaling, scrollIntoView, and scaled rowLayout"
	)
	check(
		string.find(src, 'backdrop.Name = "ModalBackdrop"', 1, true) ~= nil
			and string.find(src, "backdrop.Selectable = false", 1, true) ~= nil
			and string.find(src, "lastExternalFocus", 1, true) ~= nil
			and string.find(src, "listPad.PaddingBottom = UDim.new(0, 12)", 1, true) ~= nil,
		"G205: ReportMenu wires ModalBackdrop, focus restoration, and 12 px bottom scroll headroom"
	)
end

-- G151: ModerationUiHelper.rowLayout scales stacked & inline heights cleanly at PreferredTextSize Largest (1.4x)
do
	local stackedBase = Helper.rowLayout(295, 1.0)
	local stackedLarge = Helper.rowLayout(295, 1.4)
	check(
		stackedLarge.nameHeight > stackedBase.nameHeight
			and stackedLarge.rowHeight > stackedBase.rowHeight
			and stackedLarge.buttonHeight >= 44
			and stackedLarge.block.y + stackedLarge.block.h <= stackedLarge.rowHeight,
		"G151: stacked narrow rowLayout expands headroom for 1.4x PreferredTextSize without overlap"
	)
	local inlineLarge = Helper.rowLayout(420, 1.4)
	check(
		inlineLarge.rowHeight >= inlineLarge.buttonHeight + 8 and inlineLarge.buttonHeight >= 44,
		"G151: inline rowLayout preserves >= 44 px buttons and vertical padding at 1.4x"
	)
end
