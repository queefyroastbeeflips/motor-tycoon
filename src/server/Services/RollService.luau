--!strict
-- RollService: opens crates for Gold Bolts (docs/DESIGN/ROLLS_AUCTION_PREMIUM.md). Flag rolls. These are paid random
-- items, so a player PolicyService restricts (or one it cannot be asked about) never rolls.
-- The screen is client/RollUi. Studio hook: ServerStorage.DevRolls:Fire(player, "give" | "odds" | "roll", crateIdOrAmount).

local HttpService = game:GetService("HttpService")
local PolicyService = game:GetService("PolicyService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Rolls = require(ReplicatedStorage.Shared.Config.Rolls)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Bolts = require(script.Parent.Bolts)
local DataService = require(script.Parent.DataService)
local Items = require(script.Parent.Items)
local PartStash = require(script.Parent.PartStash)

local RollService = {}

local LOG_KEEP = 50

local rng = Random.new()
local allowed: { [Player]: boolean } = {} -- only a successful answer is remembered

-- Yields on first use.
function RollService.allowedFor(player: Player): boolean
	if allowed[player] ~= nil then
		return allowed[player]
	end
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	if not ok or typeof(info) ~= "table" then
		return false
	end
	allowed[player] = (info :: any).ArePaidRandomItemsRestricted == false
	return allowed[player]
end

-- What was rolled (a part entry or an item), or nil and the reason. Nothing is charged unless it is given.
function RollService.roll(player: Player, crateId: unknown): (any?, string?)
	if not Flags.enabled("rolls") or typeof(crateId) ~= "string" then
		return nil, "off"
	end
	local crate = Rolls.CRATES[crateId]
	if not crate then
		return nil, "no such crate"
	end
	if not RollService.allowedFor(player) then
		return nil, "Rolls are not available for your account."
	end
	-- No yield from here on: the charge and the part go together.
	local data = DataService.get(player)
	if not data then
		return nil, "no data"
	end
	local prizes = crate.items
	if prizes then
		if #data.items >= Items.CAP then
			return nil, "Your collection is full."
		end
	elseif #data.stash >= PartStash.CAP then
		return nil, "Your Parts Stash is full."
	end
	if not Bolts.spend(player, crate.price) then
		return nil, "Not enough Gold Bolts."
	end
	local pity = data.rolls.pity[crateId] or 0
	local outcome = Rolls.pick(Rolls.odds(crate, pity), rng:NextNumber())
	data.rolls.pity[crateId] = Rolls.nextPity(crate, pity, outcome)
	local id = HttpService:GenerateGUID(false)
	local entry: any, defId: string
	if prizes then
		defId = prizes[outcome].id
		entry = Items.add(data, id, defId, "roll:" .. crateId, os.time())
	else
		local ids = Rolls.parts()
		defId = ids[math.min(math.floor(rng:NextNumber() * #ids) + 1, #ids)]
		local condition = PartCatalog.rollCondition(rng :: any, false, false)
		entry = {
			d = defId,
			r = outcome,
			c = condition,
			v = PartCatalog.value(defId, outcome, condition),
			i = id,
		}
		PartStash.add(data, entry, os.time())
	end
	local log = data.rolls.log
	table.insert(log, { id = id, crate = crateId, item = defId, at = os.time() })
	while #log > LOG_KEEP do
		table.remove(log, 1)
	end
	DataService.markDirty(player)
	return entry, nil
end

-- What the screen shows. Yields the first time (PolicyService).
function RollService.state(player: Player, message: string?, open: boolean?): any?
	if not Flags.enabled("rolls") then
		return nil
	end
	local allow = RollService.allowedFor(player)
	local data = DataService.get(player)
	if not data then
		return nil
	end
	player:SetAttribute("GoldBolts", data.bolts)
	local crates = {}
	for _, id in Rolls.ORDER do
		local crate = Rolls.CRATES[id]
		table.insert(crates, {
			id = id,
			name = crate.name,
			tab = crate.tab,
			price = crate.price,
			lines = Rolls.describe(crate, data.rolls.pity[id] or 0),
		})
	end
	return {
		bolts = data.bolts,
		allowed = allow,
		crates = crates,
		message = message,
		open = open,
	}
end

-- One request from the screen.
function RollService.action(player: Player, action: unknown, crateId: unknown): any?
	if not Flags.enabled("rolls") then
		return nil
	end
	if action == "open" then
		return RollService.state(player, nil, true)
	elseif action == "roll" then
		local entry, reason = RollService.roll(player, crateId)
		local message = reason
		local crate = if typeof(crateId) == "string" then Rolls.CRATES[crateId] else nil
		if entry and crate and crate.items then
			local name = entry.d
			for _, prize in crate.items do
				if prize.id == entry.d then
					name = prize.name
				end
			end
			message = string.format("You got %s paint. Pick it in the Paint menu.", name)
		elseif entry then
			message = string.format(
				"You got a %s %s (%s). It is in your Parts Stash.",
				PartCatalog.RARITY_NAMES[entry.r],
				PartCatalog.byId[entry.d].name,
				PartCatalog.CONDITION_NAMES[entry.c]
			)
		end
		return RollService.state(player, message, nil)
	end
	return nil
end

function RollService.start()
	Remotes.get("RollAction").OnServerEvent
		:Connect(function(player: Player, action: unknown, crateId: unknown)
			if not RateLimit.allow(player, "RollAction") then
				return
			end
			local state = RollService.action(player, action, crateId)
			if state and player.Parent then
				Remotes.get("RollState"):FireClient(player, state)
			end
		end)
	-- The client shows its button only while the flag is on.
	task.spawn(function()
		while true do
			ReplicatedStorage:SetAttribute(
				"RollsActive",
				if Flags.enabled("rolls") then true else nil
			)
			task.wait(1)
		end
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		allowed[player] = nil
	end)
	if not RunService:IsStudio() then
		return
	end
	local hook = Instance.new("BindableEvent")
	hook.Name = "DevRolls"
	hook.Parent = game:GetService("ServerStorage")
	hook.Event:Connect(function(player: Player, action: string, what: any)
		local data = DataService.get(player)
		if not data then
			return
		end
		if action == "give" then
			print("[DevRolls] give", Bolts.add(player, what), "bolts", data.bolts)
		elseif action == "odds" then
			local crate = Rolls.CRATES[what]
			if crate then
				print(
					"[DevRolls]\n"
						.. table.concat(Rolls.describe(crate, data.rolls.pity[what] or 0), "\n")
				)
			end
		elseif action == "roll" then
			local entry, reason = RollService.roll(player, what)
			print(
				"[DevRolls] roll",
				entry and entry.d,
				entry and entry.r,
				reason,
				"bolts",
				data.bolts
			)
		end
	end)
end

return RollService
