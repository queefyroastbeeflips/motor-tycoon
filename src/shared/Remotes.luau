--!strict
-- Remote names in one place. Server creates them; client waits for them.
-- Every handler validates arguments and acts on server state only.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FOLDER_NAME = "MotorRemotes"

local Remotes = {}

Remotes.NAMES = {
	"Purchase", -- client -> server: shop id, item id (only within 30 studs of that shop stand)
	"Notify",
	"OpenShop",
	"PlaceMachine", -- client -> server: machineId, cx, cz, rot
	"YardState", -- server -> client: { unplaced = { [machineId] = count } }
	"RequestYard", -- client -> server: ask for a YardState refresh
	"Objective", -- server -> client: { index, total, text? } current onboarding objective
	"ContractState", -- server -> client: { open: boolean, contracts: { {materialId, qty, reward, secondsLeft} } }
	"DeliverContract", -- client -> server: contract index (1..3)
	"CodexState", -- server -> client: { found = { [id] = bool }, paid = { [groupKey] = bool } }
	"RequestCodex", -- client -> server: ask for a CodexState refresh
	"SetPaint", -- client -> server: paint color index 1..6 for the player's truck
	"DismantleStep", -- server -> client: { object, stage, total, loot? } after each accepted dismantle step
	"PartsAction", -- client -> server: "buy" | "fit" | "build" | "open", part or recipe id (truck parts at the Starter Garage)
	"DecorAction", -- client -> server: "buy" item id | "place" slot 1..8, item id or "" to clear (yard decorations)
	"DecorState", -- server -> client: { owned = { [id] = true }, placed = { [slot] = id }, open = boolean? }
	"Celebrate", -- server -> client: { title, subtitle } joyful-moment banner with confetti
	"TitleAction", -- client -> server: "open" | "select", title id (over-head title and Stats panel)
	"ModerationAction", -- client -> server: "report" userId reason id | "block" userId | "unblock" userId (flag moderation)
	"TitleState", -- server -> client: { titles = { { id, name, how, earned } }, selected, stats numbers, open = boolean? }
	"BuildAction", -- client -> server: "place" piece id, x, z, level, turn | "remove" piece code (flag building)
	"PlotAccess", -- client -> server: "set" userId role | "clear" (who can visit your yard, flag plotAccess)
	"PlotAccessState", -- server -> client: { rows = { { userId, name, role } }, open }
	"Sprint", -- client -> server: true while the sprint button is down (flag sprint)
	"PartsState", -- server -> client: { owned = { [id] = true }, fitted = { [slot] = id }, recipes = rows, open = boolean? }
	"RollAction", -- client -> server: "open" | "roll", crate id (flag rolls)
	"RollState", -- server -> client: { bolts, allowed, crates = { { id, name, price, lines } }, message?, open? }
	"WinchAction", -- client -> server: "hook" | "reel" true/false | "release" (flag winch)
	"WinchState", -- server -> client: { active, tension, reeling, cable, overload, left }
	"TrialAction", -- client -> server: "start" trialId | "finish" (flag timeTrials)
	"AuctionAction", -- client -> server: "open" | "list" kind id price | "cancel" id | "buy" sellerId id | "collect"
	"AuctionState", -- server -> client: { buy, sell, mine, due, fee, message?, open? }
	"TruckHelp", -- client -> server: "flip" | "recall" (Flip truck / Bring my truck, flag truckHelp)
	"PinGoal", -- client -> server: shop item id to save for, or "" to clear (LAUNCH_SPECS L7)
	"Settings", -- client -> server: key, value from the settings panel, or "reset" (LAUNCH_SPECS L4)
	"Horn", -- client -> server: no payload, sound the driver's horn (LAUNCH_SPECS L3; off while Audio.IDS.horn is "")
	"RedeemCode", -- client -> server: the text typed in Settings > Codes (DETAILS_BOOK 13)
	"Lights", -- client -> server: true/false, the driver's own headlights (LAUNCH_SPECS L3, flag headlights)
	"TradeRequest", -- client -> server: the other player's user id (flag trading, docs/TRADING_SPEC.md)
	"TradeReply", -- client -> server: request id, accept true/false
	"TradeOffer", -- client -> server: session id, list of { kind, id } (ids only, never a value, a name or coins)
	"TradeLock", -- client -> server: session id, true (lock) or false (take the lock back)
	"TradeConfirm", -- client -> server: session id, the offer version the player saw
	"TradeCancel", -- client -> server: session id
	"TradeInvite", -- server -> client: { id, from, seconds } someone asks to trade
	"TradeState", -- server -> client: { open, id, version, wait, you, them, inventory } or { open = false, state }
	"JobAction", -- client -> server: "claim" or "reroll" and a job index (whole number), or "open" (flag dailyJobs)
	"CrewAction", -- client -> server: exactly "hire" (flag yardCrew); state comes back as Crew* player attributes
	"PassAction", -- client -> server: "claim", a level (whole number) and a track "free" or "premium" (flag seasonPass)
	"JobState", -- server -> client: { rows = { { index, label, target, progress, claimed, reward } }, canReroll }
	"PartRoutes", -- server -> client: { rows = { PartRoutes.Row } } parts of the last stripped wreck (flag partRarity)
	"ConvoyState", -- server -> client: ConvoyService.snapshot() fields, or { open = false, receipt = { complete, total, bonus, rows } } (flag convoyV2)
}

-- Server: create every remote up front so clients never wait on one that has not been used yet.
function Remotes.init()
	for _, name in Remotes.NAMES do
		Remotes.get(name)
	end
end

function Remotes.get(name: string): RemoteEvent
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if RunService:IsServer() then
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = FOLDER_NAME
			folder.Parent = ReplicatedStorage
		end
		local existing = folder:FindFirstChild(name)
		if existing then
			return existing :: RemoteEvent
		end
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	folder = ReplicatedStorage:WaitForChild(FOLDER_NAME)
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
