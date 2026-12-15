--!strict
-- TownRepService (C76, flag townRep): a sale worth at least TownRep.MIN_SALE inside a town earns a favor there;
-- reaching a level pays a one-time bonus through Ledger and sets the player attribute "Rep_<town>" (level).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local TownRep = require(ReplicatedStorage.Shared.Config.TownRep)

local TownRepService = {}

-- Returns the new favor count, or nil when nothing was earned.
function TownRepService.report(player: Player, town: string?, saleValue: number): number?
	if
		not Flags.enabled("townRep")
		or town == nil
		or not TownRep.isTown(town)
		or not TownRep.earns(saleValue)
	then
		return nil
	end
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local have = TownRep.favors(data.discoveries, town)
	if have >= TownRep.MAX_FAVORS then
		return nil
	end
	data.discoveries[TownRep.favorKey(town, have + 1)] = true
	DataService.markDirty(player)
	local favors = have + 1
	for _, l in TownRep.LEVELS do
		local key = TownRep.levelKey(town, l.level)
		if favors >= l.favors and not data.discoveries[key] then
			data.discoveries[key] = true
			Ledger.source(player, "codex", l.money)
			NotifyService.send(
				player,
				string.format("%s reputation level %d: +$%d. %s", town, l.level, l.money, l.perk)
			)
		end
	end
	player:SetAttribute("Rep_" .. town, TownRep.levelFor(favors))
	return favors
end

return TownRepService
