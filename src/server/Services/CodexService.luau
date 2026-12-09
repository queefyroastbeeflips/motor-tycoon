--!strict
-- CodexService: first-time discoveries of materials and salvage types. Pays a small bonus per entry and a
-- one-time milestone per completed group. Saved in data.discoveries (codex_<id>, codex_milestone_<n>).
-- Bonuses are money only (not counted toward totalEarned). Spec: docs/PLANNER.md (Salvage Codex).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Codex = require(ReplicatedStorage.Shared.Config.Codex)
local Materials = require(ReplicatedStorage.Shared.Config.Materials)
local Mutations = require(ReplicatedStorage.Shared.Config.Mutations)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local SalvageObjects = require(ReplicatedStorage.Shared.Config.SalvageObjects)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local BadgeAwardService = require(script.Parent.BadgeAwardService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)

local CodexService = {}

local function nameOf(id: string): string
	local m = Materials[id]
	if m then
		return m.displayName
	end
	local s = SalvageObjects[id]
	if s then
		return s.displayName
	end
	local mut = Mutations.byId(id)
	if mut then
		return mut.displayName
	end
	return Codex.EXTRA_NAMES[id] or id
end

-- State sent to the client: which ids are discovered and which milestones are paid.
function CodexService.pushState(player: Player)
	local data = DataService.get(player)
	if not data then
		return
	end
	local found: { [string]: boolean } = {}
	for _, group in Codex.GROUPS do
		for _, id in group.ids do
			found[id] = data.discoveries[Codex.discoveryKey(id)] == true
		end
	end
	local paid: { [string]: boolean } = {}
	for _, group in Codex.GROUPS do
		paid[group.key] = data.discoveries[group.milestoneKey] == true
	end
	Remotes.get("CodexState"):FireClient(player, { found = found, paid = paid })
end

-- Marks an id discovered (material or salvage type). Returns true if it was new.
function CodexService.discover(player: Player, id: string): boolean
	local group = Codex.groupOf(id)
	local data = DataService.get(player)
	if not group or not data then
		return false
	end
	local key = Codex.discoveryKey(id)
	if data.discoveries[key] then
		return false
	end
	data.discoveries[key] = true
	if group.key == "rare" then
		require(script.Parent.FirstTipService).report(player, "rare") -- lazy: loads after CodexService
	end
	-- A rare find may become a trophy on the truck right away (lazy require: VehicleService loads later).
	task.defer(function()
		require(script.Parent.VehicleService).refreshTrophies(player)
		require(script.Parent.DecorService).refresh(player) -- the yard trophy shelf
	end)
	Ledger.source(player, "codex", group.entryBonus)
	NotifyService.send(
		player,
		string.format("Codex: %s discovered (+$%d)", nameOf(id), group.entryBonus)
	)
	-- Milestone: every id in the group found, paid once.
	if group.milestone > 0 and not data.discoveries[group.milestoneKey] then
		local complete = true
		for _, other in group.ids do
			if not data.discoveries[Codex.discoveryKey(other)] then
				complete = false
				break
			end
		end
		if complete then
			data.discoveries[group.milestoneKey] = true
			Ledger.source(player, "codex", group.milestone)
			BadgeAwardService.award(player, "bookworm")
			NotifyService.send(
				player,
				string.format("Codex complete: %s! +$%d", group.title, group.milestone)
			)
		end
	end
	-- Entry-count milestones.
	local total = Codex.countEntries(data.discoveries)
	for _, ms in Codex.COUNT_MILESTONES do
		if total >= ms.count and not data.discoveries[ms.key] then
			data.discoveries[ms.key] = true
			Ledger.source(player, "codex", ms.money)
			NotifyService.send(player, string.format("Codex milestone: %s +$%d", ms.text, ms.money))
		end
	end
	DataService.markDirty(player)
	CodexService.pushState(player)
	return true
end

function CodexService.start()
	Remotes.get("RequestCodex").OnServerEvent:Connect(function(player: Player)
		if not RateLimit.allow(player, "RequestCodex") then
			return
		end
		CodexService.pushState(player)
	end)
	Players.PlayerAdded:Connect(function(player: Player)
		task.spawn(function()
			-- Wait for the profile, then give the client its first state.
			for _ = 1, 60 do
				if DataService.get(player) then
					break
				end
				task.wait(0.5)
			end
			CodexService.pushState(player)
		end)
	end)
end

return CodexService
