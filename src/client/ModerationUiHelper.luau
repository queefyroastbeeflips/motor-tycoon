--!strict
-- Pure testable moderation UI helper (G60):
--   * Parses server BlockedIds attribute
--   * Manages local client-side mute state & safe TextChatService filtering
--   * Provides a 2-step confirmation state machine for Report and Block
--   * Computes responsive >= 44 px player row & phone-safe opener layouts
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Moderation = require(
	ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("Moderation")
)
local Strings = require(script.Parent:WaitForChild("Strings"))

local ModerationUiHelper = {}

ModerationUiHelper.PANEL_MAX_W = 460
ModerationUiHelper.PANEL_MAX_H = 400
ModerationUiHelper.MIN_TOUCH_TARGET = 44

export type MuteState = { [number]: boolean }
export type PendingMode = "report" | "block"

export type ConfirmState = {
	pendingMode: PendingMode?,
	targetUserId: number?,
	targetName: string?,
}

export type StatusKind = "reported" | "muted" | "unmuted" | "blocked" | "unblocked"

export type ButtonRect = {
	x: number,
	y: number,
	w: number,
	h: number,
}

export type RowLayout = {
	stacked: boolean,
	rowWidth: number,
	rowHeight: number,
	buttonHeight: number,
	nameX: number,
	nameY: number,
	nameWidth: number,
	nameHeight: number,
	report: ButtonRect,
	mute: ButtonRect,
	block: ButtonRect,
}

export type OpenerLayout = {
	anchorX: number,
	anchorY: number,
	scaleX: number,
	offsetX: number,
	scaleY: number,
	offsetY: number,
	width: number,
	height: number,
	mode: "desktop" | "phone_portrait" | "phone_landscape",
}

local STATUS_KEY_BY_KIND: { [StatusKind]: string } = {
	reported = "REPORT_STATUS_REPORTED_FMT",
	muted = "REPORT_STATUS_MUTED_FMT",
	unmuted = "REPORT_STATUS_UNMUTED_FMT",
	blocked = "REPORT_STATUS_BLOCKED_FMT",
	unblocked = "REPORT_STATUS_UNBLOCKED_FMT",
}

local function validUserId(userId: unknown): number?
	if typeof(userId) == "number" and userId == userId and userId > 0 and userId % 1 == 0 then
		return userId
	end
	return nil
end

-- Parses comma-separated user ids from the player's BlockedIds attribute.
function ModerationUiHelper.parseBlockedIds(raw: unknown): { [number]: boolean }
	local set: { [number]: boolean } = {}
	if typeof(raw) ~= "string" then
		return set
	end
	for idStr in string.gmatch(raw, "%d+") do
		local id = tonumber(idStr)
		if id and id > 0 and id % 1 == 0 then
			set[id] = true
		end
	end
	return set
end

function ModerationUiHelper.newMuteState(): MuteState
	return {}
end

function ModerationUiHelper.isMuted(state: MuteState?, userId: unknown): boolean
	if typeof(state) ~= "table" then
		return false
	end
	local uid = validUserId(userId)
	if not uid then
		return false
	end
	return state[uid] == true
end

function ModerationUiHelper.setMuted(state: MuteState, userId: unknown, muted: boolean): boolean
	local uid = validUserId(userId)
	if not uid or typeof(state) ~= "table" then
		return false
	end
	local nextMuted = muted == true
	if nextMuted then
		state[uid] = true
	else
		state[uid] = nil
	end
	return nextMuted
end

function ModerationUiHelper.toggleMute(state: MuteState, userId: unknown): boolean
	local nextMuted = not ModerationUiHelper.isMuted(state, userId)
	return ModerationUiHelper.setMuted(state, userId, nextMuted)
end

-- Returns true if an incoming TextChatMessage originates from a locally muted player.
function ModerationUiHelper.shouldSuppressMessage(state: MuteState?, message: any): boolean
	if not message then
		return false
	end
	local ok, uid = pcall(function()
		local source = message.TextSource
		if source ~= nil and source.UserId ~= nil then
			return source.UserId
		end
		return message.UserId
	end)
	if not ok then
		return false
	end
	return ModerationUiHelper.isMuted(state, uid)
end

local function isTextSource(inst: any): boolean
	if not inst then
		return false
	end
	local ok, matched = pcall(function()
		if typeof(inst.IsA) == "function" and inst:IsA("TextSource") then
			return true
		end
		return inst.ClassName == "TextSource"
	end)
	return ok and matched == true
end

-- Updates CanSend on existing TextSource instances so muted speakers stay silent locally.
function ModerationUiHelper.syncTextChatSources(state: MuteState, textChatService: any?): number
	local updated = 0
	local ok = pcall(function()
		local svc = textChatService or game:GetService("TextChatService")
		if not svc then
			return
		end
		local channels = if typeof(svc.FindFirstChild) == "function"
			then svc:FindFirstChild("TextChannels")
			else svc.TextChannels
		local root = channels or svc
		if not root or typeof(root.GetDescendants) ~= "function" then
			return
		end
		for _, desc in root:GetDescendants() do
			if isTextSource(desc) then
				local uid = desc.UserId
				if validUserId(uid) then
					desc.CanSend = not ModerationUiHelper.isMuted(state, uid)
					updated += 1
				end
			end
		end
	end)
	return if ok then updated else 0
end

-- Installs OnIncomingMessage and TextSource watchers safely (no-op under headless/legacy chat).
function ModerationUiHelper.installTextChatHook(
	state: MuteState,
	textChatService: any?,
	makeProps: (() -> any)?
): boolean
	local ok = pcall(function()
		local svc = textChatService or game:GetService("TextChatService")
		if not svc then
			error("TextChatService unavailable")
		end
		local prevHook = svc.OnIncomingMessage
		svc.OnIncomingMessage = function(message: any)
			if ModerationUiHelper.shouldSuppressMessage(state, message) then
				local okProps, props = pcall(function()
					local p = if makeProps
						then makeProps()
						else Instance.new("TextChatMessageProperties")
					p.Text = ""
					p.PrefixText = ""
					return p
				end)
				if okProps then
					return props
				end
				return nil
			end
			if typeof(prevHook) == "function" then
				return prevHook(message)
			end
			return nil
		end

		local channels = if typeof(svc.FindFirstChild) == "function"
			then svc:FindFirstChild("TextChannels")
			else svc.TextChannels
		local root = channels or svc
		if root and root.DescendantAdded and typeof(root.DescendantAdded.Connect) == "function" then
			root.DescendantAdded:Connect(function(desc: any)
				pcall(function()
					if isTextSource(desc) and validUserId(desc.UserId) then
						desc.CanSend = not ModerationUiHelper.isMuted(state, desc.UserId)
					end
				end)
			end)
		end
	end)
	if ok then
		ModerationUiHelper.syncTextChatSources(state, textChatService)
	end
	return ok
end

function ModerationUiHelper.newConfirmState(): ConfirmState
	return {
		pendingMode = nil,
		targetUserId = nil,
		targetName = nil,
	}
end

function ModerationUiHelper.cancelConfirm(state: ConfirmState): ConfirmState
	state.pendingMode = nil
	state.targetUserId = nil
	state.targetName = nil
	return state
end

function ModerationUiHelper.beginReport(
	state: ConfirmState,
	userId: unknown,
	displayName: unknown
): ConfirmState
	local uid = validUserId(userId)
	if not uid then
		return ModerationUiHelper.cancelConfirm(state)
	end
	state.pendingMode = "report"
	state.targetUserId = uid
	state.targetName = if typeof(displayName) == "string" and #displayName > 0
		then displayName
		else tostring(uid)
	return state
end

function ModerationUiHelper.beginBlock(
	state: ConfirmState,
	userId: unknown,
	displayName: unknown
): ConfirmState
	local uid = validUserId(userId)
	if not uid then
		return ModerationUiHelper.cancelConfirm(state)
	end
	state.pendingMode = "block"
	state.targetUserId = uid
	state.targetName = if typeof(displayName) == "string" and #displayName > 0
		then displayName
		else tostring(uid)
	return state
end

function ModerationUiHelper.confirmReport(
	state: ConfirmState,
	reason: unknown
): (boolean, number?, string?)
	local uid = validUserId(state.targetUserId)
	if state.pendingMode ~= "report" or not uid then
		return false, nil, nil
	end
	if not Moderation.validReason(reason) then
		return false, nil, nil
	end
	ModerationUiHelper.cancelConfirm(state)
	return true, uid, reason :: string
end

function ModerationUiHelper.confirmBlock(state: ConfirmState): (boolean, number?)
	local uid = validUserId(state.targetUserId)
	if state.pendingMode ~= "block" or not uid then
		return false, nil
	end
	ModerationUiHelper.cancelConfirm(state)
	return true, uid
end

function ModerationUiHelper.statusMessage(kind: StatusKind, displayName: unknown): string
	local key = STATUS_KEY_BY_KIND[kind]
	if not key then
		return ""
	end
	local name = if typeof(displayName) == "string" and #displayName > 0
		then displayName
		else Strings.t("PLAYER_FALLBACK")
	return Strings.fmt(key, name)
end

-- Computes player row geometry with >= 44 px tall buttons (stacked on narrow phones, inline on PC/tablet)
-- and scales row/name headroom when PreferredTextSize > 1.
function ModerationUiHelper.rowLayout(rowWidth: number, textScale: number?): RowLayout
	local width = if typeof(rowWidth) == "number" and rowWidth == rowWidth
		then math.max(220, math.floor(rowWidth))
		else 400
	local scale = if typeof(textScale) == "number" and textScale == textScale
		then math.clamp(textScale, 1, 1.6)
		else 1
	local btnH = math.max(
		ModerationUiHelper.MIN_TOUCH_TARGET,
		math.floor(ModerationUiHelper.MIN_TOUCH_TARGET * (1 + (scale - 1) * 0.35) + 0.5)
	)
	local gap = 6
	local stacked = width < 360
	if stacked then
		local btnW = math.max(btnH, math.floor((width - gap * 2) / 3))
		local lastW = math.max(btnH, width - (btnW + gap) * 2)
		local nameH = math.max(22, math.floor(22 * scale + 0.5))
		local btnY = nameH + 6
		return {
			stacked = true,
			rowWidth = width,
			rowHeight = math.max(78, btnY + btnH + 6),
			buttonHeight = btnH,
			nameX = 4,
			nameY = 2,
			nameWidth = math.max(80, width - 8),
			nameHeight = nameH,
			report = { x = 0, y = btnY, w = btnW, h = btnH },
			mute = { x = btnW + gap, y = btnY, w = btnW, h = btnH },
			block = { x = (btnW + gap) * 2, y = btnY, w = lastW, h = btnH },
		}
	end

	local reportW = 74
	local muteW = 82
	local blockW = 86
	local totalBtnW = reportW + muteW + blockW + gap * 2
	local nameW = math.max(80, width - totalBtnW - 8)
	local startX = width - totalBtnW
	return {
		stacked = false,
		rowWidth = width,
		rowHeight = math.max(52, btnH + 8),
		buttonHeight = btnH,
		nameX = 4,
		nameY = 4,
		nameWidth = nameW,
		nameHeight = btnH,
		report = { x = startX, y = 4, w = reportW, h = btnH },
		mute = { x = startX + reportW + gap, y = 4, w = muteW, h = btnH },
		block = { x = startX + reportW + gap + muteW + gap, y = 4, w = blockW, h = btnH },
	}
end

-- Computes phone-safe ReportOpen position that never overlaps bottom-right Jump/Sprint/Lights/Horn buttons.
function ModerationUiHelper.openerLayout(
	viewportW: number,
	viewportH: number,
	touchEnabled: boolean
): OpenerLayout
	local vw = if typeof(viewportW) == "number" and viewportW > 0 then viewportW else 1920
	local vh = if typeof(viewportH) == "number" and viewportH > 0 then viewportH else 1080
	local width = 84
	local height = ModerationUiHelper.MIN_TOUCH_TARGET
	if vh < 500 then
		return {
			anchorX = 1,
			anchorY = 0,
			scaleX = 1,
			offsetX = -126,
			scaleY = 0,
			offsetY = 14,
			width = width,
			height = height,
			mode = "phone_landscape",
		}
	elseif touchEnabled or vw < 600 then
		return {
			anchorX = 1,
			anchorY = 1,
			scaleX = 1,
			offsetX = -12,
			scaleY = 1,
			offsetY = -284,
			width = width,
			height = height,
			mode = "phone_portrait",
		}
	end
	return {
		anchorX = 1,
		anchorY = 1,
		scaleX = 1,
		offsetX = -12,
		scaleY = 1,
		offsetY = -12,
		width = width,
		height = height,
		mode = "desktop",
	}
end

return ModerationUiHelper
