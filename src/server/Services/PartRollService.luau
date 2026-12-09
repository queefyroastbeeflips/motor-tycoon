--!strict
-- PartRollService (BUILD_QUEUE_V2 V2-1): rolls rarity and condition for a stripped wreck, off unless Flags.partRarity.
-- Pay stays as materials. A wreck whose parts roll better than average pays proportionally more of the non-rare
-- materials, and a poor one less, so the long-run average matches the old pay.
-- The roll is kept per wreck until it is paid out, so a refused last step (full hands) cannot be used to re-roll.
-- Pity is saved per player and source tier (PlayerData.rarityPity, schema v15, UPDATE1_SPECS U2), so leaving and rejoining
-- keeps it. Counted in rolled parts, as before.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local PartCatalog = require(game.ReplicatedStorage.Shared.Config.PartCatalog)
local PartRoutes = require(game.ReplicatedStorage.Shared.Config.PartRoutes)
local Remotes = require(game.ReplicatedStorage.Shared.Remotes)
local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local WeatherService = require(script.Parent.WeatherService)
local WreckClassService = require(script.Parent.WreckClassService)

local PartRollService = {}

-- Salvage types that are cars, and the rarity table (source tier) each rolls on.
local SOURCE_TIER: { [string]: string } = { CarWreck = "A", PileupWreck = "E", NightWreck = "E" }
local PLAIN_CLASS = "Sedan" -- event and night wrecks, and everything while wreckClasses is off
local MIN_FACTOR, MAX_FACTOR = 0.5, 2.5

export type Roll = { defId: string, rarity: number, condition: number }
export type Result = { rolls: { Roll }, factor: number, tier: string, pity: number }

local rng = Random.new()
local pity: { [Player]: number } = {} -- only used when the player has no save loaded
local pending: { [Instance]: Result } = {}
local watched: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

Players.PlayerRemoving:Connect(function(player: Player)
	pity[player] = nil
end)

-- Average value of one rolled part relative to its base value, for this tier (pity left out).
local function expectedMult(tier: string): number
	local rarity, condition = 0, 0
	for i, chance in PartCatalog.ODDS[tier] do
		rarity += chance / 100 * PartCatalog.RARITY_VALUE[i]
	end
	for i, chance in PartCatalog.CONDITION_ODDS do
		condition += chance / 100 * PartCatalog.CONDITION_VALUE[i]
	end
	return rarity * condition
end

function PartRollService.roll(player: Player, object: Instance, typeId: string): Result?
	local tier = SOURCE_TIER[typeId]
	if not tier or not Flags.enabled("partRarity") then
		return nil
	end
	local kept = pending[object]
	if kept then
		return kept
	end
	local data: any = DataService.get(player)
	local count = if data and data.rarityPity then data.rarityPity[tier] or 0 else pity[player] or 0
	local rain = WeatherService.get() ~= "Clear"
	local rolls: { Roll } = {}
	local value, expected = 0, 0
	local class = WreckClassService.classOf(object) or PLAIN_CLASS
	local floor = PartCatalog.RARITY_FLOOR[class] or 1
	for _, defId in PartCatalog.CLASSES[class].parts do
		local rarity = math.max(floor, PartCatalog.rollRarity(tier, count, rng))
		local condition = PartCatalog.rollCondition(rng, rain)
		count = PartCatalog.nextPity(count, rarity)
		table.insert(rolls, { defId = defId, rarity = rarity, condition = condition })
		value += PartCatalog.value(defId, rarity, condition)
		expected += PartCatalog.byId[defId].baseValue * expectedMult(tier)
	end
	local result = {
		rolls = rolls,
		factor = math.clamp(value / expected, MIN_FACTOR, MAX_FACTOR),
		tier = tier,
		pity = count,
	}
	pending[object] = result
	-- A wreck destroyed before payout (Night Wreck at dawn, event end) must not keep its roll.
	if not watched[object] then
		watched[object] = true
		object.Destroying:Connect(function()
			pending[object] = nil
		end)
	end
	return result
end

-- Scales the non-rare quantities, rounding randomly so the average is exact; never takes a material to zero.
function PartRollService.scale(rewards: { [string]: number }, factor: number)
	for id, quantity in rewards do
		local material = Materials[id]
		if not (material and material.rare == true) then
			rewards[id] = math.max(1, math.floor(quantity * factor + rng:NextNumber()))
		end
	end
end

-- Called once the loot has really been given out.
function PartRollService.commit(player: Player, object: Instance, result: Result)
	pending[object] = nil
	-- Counted from the committing player's own streak, in case someone else made the first (refused) attempt.
	local data: any = DataService.get(player)
	local count = if data and data.rarityPity
		then data.rarityPity[result.tier] or 0
		else pity[player] or 0
	for _, roll in result.rolls do
		count = PartCatalog.nextPity(count, roll.rarity)
	end
	if data and data.rarityPity then
		data.rarityPity[result.tier] = count
		DataService.markDirty(player)
	else
		pity[player] = count
	end
	-- V2-2: the read-only route panel. Every number is worked out here; the client only displays it.
	local rows = {}
	for _, roll in result.rolls do
		table.insert(rows, PartRoutes.row(roll.defId, roll.rarity, roll.condition))
	end
	Remotes.get("PartRoutes"):FireClient(player, { rows = rows })
	local best: Roll? = nil
	for _, roll in result.rolls do
		if not RunService:IsStudio() then
			pcall(function()
				game:GetService("AnalyticsService")
					:LogCustomEvent(player, "part_spawned_rarity_" .. roll.rarity, 1)
			end)
		end
		if roll.rarity >= 3 and (not best or roll.rarity > best.rarity) then
			best = roll
		end
	end
	if RunService:IsStudio() then
		local counts = { 0, 0, 0, 0, 0 }
		for _, roll in result.rolls do
			counts[roll.rarity] += 1
		end
		print(
			string.format(
				"[Parts] %s tier %s factor %.2f rarity %s pity %d",
				player.Name,
				result.tier,
				result.factor,
				table.concat(counts, "/"),
				count
			)
		)
	end
	if best then
		NotifyService.send(
			player,
			string.format(
				"%s find: %s %s!",
				PartCatalog.RARITY_NAMES[best.rarity],
				PartCatalog.CONDITION_NAMES[best.condition],
				PartCatalog.byId[best.defId].name
			)
		)
	end
end

-- A wreck that respawns or is removed drops its unclaimed roll.
function PartRollService.forget(object: Instance)
	pending[object] = nil
end

return PartRollService
