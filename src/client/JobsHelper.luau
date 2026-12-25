--!strict
-- Pure daily jobs board state and row presentation helpers (G41).
-- Keeps JobsButton gating, board state resolution, progress ratios, Claim readiness,
-- and 2-step Reroll transitions testable offline without Roblox instances.

local UiKit = require(script.Parent:WaitForChild("UiKit"))

local JobsHelper = {}

JobsHelper.TIMEOUT_SECONDS = 4

export type JobRow = {
	index: number,
	label: string,
	target: number,
	progress: number,
	claimed: boolean,
	reward: number,
}

export type BoardState = "error" | "loading" | "empty" | "ready"

export type BoardResolveOpts = {
	isLoading: boolean,
	errorText: string?,
	rows: { any }?,
	canReroll: boolean?,
}

export type ClaimState = {
	ready: boolean,
	claimed: boolean,
	label: string,
	backgroundColor: Color3,
	autoButtonColor: boolean,
}

export type RerollState = {
	canSwap: boolean,
	armed: boolean,
	label: string,
	backgroundColor: Color3,
	textColor: Color3,
	autoButtonColor: boolean,
}

export type RowState = {
	index: number,
	done: boolean,
	ratio: number,
	progressText: string,
	fillColor: Color3,
	claimState: ClaimState,
	rerollState: RerollState,
}

-- DailyJobsActive must be strictly true; missing (nil) or false treats the board as OFF.
function JobsHelper.isBoardActive(dailyJobsActiveAttr: unknown): boolean
	return dailyJobsActiveAttr == true
end

function JobsHelper.shouldShowButton(dailyJobsActiveAttr: unknown, _hasSeenState: boolean?): boolean
	return JobsHelper.isBoardActive(dailyJobsActiveAttr)
end

function JobsHelper.resolveBoardState(opts: BoardResolveOpts): BoardState
	if typeof(opts.errorText) == "string" and opts.errorText ~= "" then
		return "error"
	end
	local hasRows = opts.rows ~= nil and #(opts.rows :: { any }) > 0
	if opts.isLoading and not hasRows then
		return "loading"
	end
	if not hasRows then
		return "empty"
	end
	return "ready"
end

function JobsHelper.buildRowState(row: JobRow, canReroll: boolean, armedReroll: number?): RowState
	local pal = UiKit.PALETTE
	local done = row.target > 0 and row.progress >= row.target
	local ratio = math.clamp(row.progress / math.max(1, row.target), 0, 1)
	local p = math.floor(row.progress)
	local t = math.floor(row.target)
	local progressText = if row.claimed
		then string.format("[Claimed] %d / %d", p, t)
		elseif done then string.format("[Done] %d / %d", p, t)
		else string.format("%d / %d", p, t)

	local claimReady = done and not row.claimed
	local claimState: ClaimState = {
		ready = claimReady,
		claimed = row.claimed,
		label = if row.claimed then "Claimed" elseif claimReady then "Claim" else "In Progress",
		backgroundColor = if claimReady then pal.GREEN else pal.DISABLED,
		autoButtonColor = claimReady,
	}

	local canSwap = canReroll and not row.claimed and row.progress <= 0
	local armed = canSwap and armedReroll == row.index
	local rerollState: RerollState = {
		canSwap = canSwap,
		armed = armed,
		label = if armed then "Confirm?" else "Reroll",
		backgroundColor = if armed then pal.AMBER elseif canSwap then pal.BLUE else pal.DISABLED,
		textColor = if armed then pal.ON_GOLD else pal.TEXT,
		autoButtonColor = canSwap,
	}

	return {
		index = row.index,
		done = done,
		ratio = ratio,
		progressText = progressText,
		fillColor = if row.claimed then pal.DISABLED elseif done then pal.GREEN else pal.BLUE,
		claimState = claimState,
		rerollState = rerollState,
	}
end

-- Two-step Reroll confirmation: tap 1 arms Confirm?, tap 2 fires server "reroll".
function JobsHelper.stepReroll(
	canSwap: boolean,
	armedReroll: number?,
	rowIndex: number
): (boolean, number?)
	if not canSwap then
		return false, armedReroll
	end
	if armedReroll ~= rowIndex then
		return false, rowIndex
	end
	return true, nil
end

return JobsHelper
