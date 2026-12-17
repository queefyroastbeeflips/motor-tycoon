--!strict
-- RateLimit (planner E2): token bucket per player per key, plus flood flags.
-- Every remote handler and every state-changing ProximityPrompt goes through RateLimit.allow (directly
-- or via RateLimit.connectPrompt). Over the limit: the request is dropped and counted. A "flood" is a
-- second with at least one dropped request; 3 flood seconds inside 60 s raise a flag (player attribute
-- FloodFlag, a warn line and a ring buffer of the last 200 flags for review).
-- The limits table is mirrored in docs/REMOTES.md.

local Players = game:GetService("Players")

local RateLimit = {}

export type Limit = { rate: number, burst: number }

RateLimit.LIMITS = {
	-- client -> server remotes
	Purchase = { rate = 2, burst = 4 },
	PlaceMachine = { rate = 5, burst = 10 },
	RequestYard = { rate = 2, burst = 4 },
	RequestCodex = { rate = 2, burst = 4 },
	SetPaint = { rate = 2, burst = 4 },
	PartsAction = { rate = 4, burst = 6 },
	TitleAction = { rate = 4, burst = 6 },
	ModerationAction = { rate = 2, burst = 4 },
	DecorAction = { rate = 4, burst = 6 },
	Sprint = { rate = 5, burst = 10 },
	RollAction = { rate = 2, burst = 4 },
	AuctionAction = { rate = 3, burst = 6 },
	WinchAction = { rate = 6, burst = 10 },
	TrialAction = { rate = 2, burst = 4 },
	BuildAction = { rate = 5, burst = 10 },
	PlotAccess = { rate = 4, burst = 6 },
	DeliverContract = { rate = 0.5, burst = 1 },
	TruckHelp = { rate = 1, burst = 2 },
	PinGoal = { rate = 2, burst = 5 },
	Settings = { rate = 2, burst = 10 }, -- 10 changes per 5 s (LAUNCH_SPECS L4)
	Lights = { rate = 2, burst = 4 },
	Horn = { rate = 1.6, burst = 1 }, -- one honk per 0.6 s
	RedeemCode = { rate = 0.5, burst = 3 }, -- tight: codes must not be guessable by brute force
	TradeRequest = { rate = 0.5, burst = 2 }, -- docs/TRADING_SPEC.md
	TradeReply = { rate = 2, burst = 4 },
	TradeOffer = { rate = 4, burst = 8 },
	TradeLock = { rate = 2, burst = 4 },
	TradeConfirm = { rate = 2, burst = 4 },
	TradeCancel = { rate = 2, burst = 4 },
	JobAction = { rate = 2, burst = 4 },
	PassAction = { rate = 3, burst = 6 },
	CrewAction = { rate = 1, burst = 2 },
} :: { [string]: Limit }

local FLOOD_WINDOW = 60
local FLOOD_SECONDS = 3

type Bucket = { tokens: number, last: number }
type PlayerState = {
	buckets: { [string]: Bucket },
	dropped: number,
	floodSeconds: { number },
	flagged: boolean,
}

local state: { [Player]: PlayerState } = {}
local promptCounter = 0
RateLimit.flags = {} :: { { userId: number, key: string, at: number } }

local function stateFor(player: Player): PlayerState
	local s = state[player]
	if not s then
		s = { buckets = {}, dropped = 0, floodSeconds = {}, flagged = false }
		state[player] = s
	end
	return s
end

local function recordDrop(player: Player, s: PlayerState, key: string, now: number)
	s.dropped += 1
	local second = math.floor(now)
	local list = s.floodSeconds
	if list[#list] ~= second then
		table.insert(list, second)
	end
	while list[1] and second - list[1] >= FLOOD_WINDOW do
		table.remove(list, 1)
	end
	if #list >= FLOOD_SECONDS and not s.flagged then
		s.flagged = true
		player:SetAttribute("FloodFlag", true)
		warn(
			string.format("[RateLimit] flood flag: %s (%d) on %s", player.Name, player.UserId, key)
		)
		table.insert(RateLimit.flags, { userId = player.UserId, key = key, at = os.time() })
		if #RateLimit.flags > 200 then
			table.remove(RateLimit.flags, 1)
		end
	end
end

-- True if the request may run. `limit` overrides the table entry (used for prompts). Unknown key: false.
function RateLimit.allow(player: Player, key: string, limit: Limit?): boolean
	local l = limit or RateLimit.LIMITS[key]
	if not l then
		-- Fail closed: a typo'd or forgotten key must not leave a remote unlimited. tests/test_remote_validation.luau
		-- pins every shipped key, so this only fires for a key nobody registered.
		warn("[RateLimit] no limit for key " .. key .. "; refusing")
		return false
	end
	local s = stateFor(player)
	local now = os.clock()
	local b = s.buckets[key]
	if not b then
		b = { tokens = l.burst, last = now }
		s.buckets[key] = b
	end
	b.tokens = math.min(l.burst, b.tokens + (now - b.last) * l.rate)
	b.last = now
	if b.tokens >= 1 then
		b.tokens -= 1
		return true
	end
	recordDrop(player, s, key, now)
	return false
end

-- Dropped request count for this player (all keys).
function RateLimit.dropped(player: Player): number
	local s = state[player]
	return if s then s.dropped else 0
end

-- Position of a prompt's parent part, attachment or model.
local function promptPosition(prompt: ProximityPrompt): Vector3?
	local parent = prompt.Parent
	if parent and parent:IsA("BasePart") then
		return parent.Position
	elseif parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent and parent:IsA("Model") then
		return parent:GetPivot().Position
	end
	return nil
end

-- Controller buttons (planner Q27). Roblox shows one prompt per button, and every prompt defaults to ButtonX, so prompts
-- stacked on one object hid each other. Each keyboard key gets its own button here. No object uses two keys that share
-- a button (E F G on the garage and barn car, E G H on a machine, E F V T on the Yard Office, E R on a towable wreck).
local PAD_FOR_KEY: { [Enum.KeyCode]: Enum.KeyCode } = {
	[Enum.KeyCode.E] = Enum.KeyCode.ButtonX,
	[Enum.KeyCode.F] = Enum.KeyCode.ButtonY,
	[Enum.KeyCode.G] = Enum.KeyCode.ButtonB,
	[Enum.KeyCode.H] = Enum.KeyCode.ButtonL1,
	[Enum.KeyCode.V] = Enum.KeyCode.ButtonL1,
	[Enum.KeyCode.T] = Enum.KeyCode.ButtonR1,
	[Enum.KeyCode.R] = Enum.KeyCode.ButtonR1,
}

local function matchGamepad(prompt: ProximityPrompt)
	prompt.GamepadKeyCode = PAD_FOR_KEY[prompt.KeyboardKeyCode] or Enum.KeyCode.ButtonX
end

-- Connects a state-changing prompt with a range check (activation distance + 6 studs of slack) and a
-- rate limit of one trigger per hold time minus 20 percent (at least 0.25 s).
function RateLimit.connectPrompt(
	prompt: ProximityPrompt,
	key: string,
	handler: (Player) -> ()
): RBXScriptConnection
	matchGamepad(prompt)
	prompt:GetPropertyChangedSignal("KeyboardKeyCode"):Connect(function()
		matchGamepad(prompt)
	end)
	local minGap = math.max(0.25, prompt.HoldDuration * 0.8)
	local limit = { rate = 1 / minGap, burst = 1 }
	-- One bucket per prompt, so using two different prompts quickly is never counted as a flood.
	promptCounter += 1
	local bucketKey = string.format("prompt:%s#%d", key, promptCounter)
	return prompt.Triggered:Connect(function(player: Player)
		local root = player.Character
			and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = promptPosition(prompt)
		if not root or not at then
			return
		end
		if (root.Position - at).Magnitude > prompt.MaxActivationDistance + 6 then
			return
		end
		if not RateLimit.allow(player, bucketKey, limit) then
			return
		end
		handler(player)
	end)
end

Players.PlayerRemoving:Connect(function(player: Player)
	state[player] = nil
end)

return RateLimit
