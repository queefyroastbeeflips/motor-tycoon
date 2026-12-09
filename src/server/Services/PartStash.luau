--!strict
-- PartStash (BUILD_QUEUE_V2 V2-5): the saved side of physical parts. Plain functions on PlayerData, no Instances.
--   data.worldParts  a mirror of every part this player has out in the world. A part leaves the mirror only when it
--                    is sold, despawns or is stored, so a leave, a shutdown or a crash (up to the last autosave)
--                    loses nothing: whatever is still listed is put away on the next visit (settle).
--   data.stash       stored parts, at most CAP
--   data.lostFound   what did not fit; it waits there for its owner with no time limit (LAUNCH_SPECS L8, the never-
--                    lose-progress pillar). EXPIRE = true brings back the old rule (sold at half value after a day).
-- No function here yields, so a part can never be in two lists.

local PartCatalog = require(game.ReplicatedStorage.Shared.Config.PartCatalog)
local Types = require(game.ReplicatedStorage.Shared.Types)

local PartStash = {}

PartStash.CAP = 60
PartStash.EXPIRE = false -- LAUNCH_SPECS L8: lost-and-found never auto-sells
PartStash.LOST_SECONDS = 24 * 60 * 60
PartStash.LOST_RATE = 0.5

-- Stores an entry that is in no list yet. Returns where it went.
function PartStash.add(
	data: Types.PlayerData,
	entry: Types.PartEntry,
	now: number
): "stash" | "lost"
	if #data.stash < PartStash.CAP then
		entry.t = nil
		table.insert(data.stash, entry)
		return "stash"
	end
	entry.t = now
	table.insert(data.lostFound, entry)
	return "lost"
end

function PartStash.track(data: Types.PlayerData, entry: Types.PartEntry)
	table.insert(data.worldParts, entry)
end

function PartStash.untrack(data: Types.PlayerData, entry: Types.PartEntry): boolean
	local index = table.find(data.worldParts, entry)
	if not index then
		return false
	end
	table.remove(data.worldParts, index)
	return true
end

-- Puts away everything left in the world mirror by an earlier visit. Returns stored, lost-and-found counts.
function PartStash.settle(data: Types.PlayerData, now: number): (number, number)
	local stored, lost = 0, 0
	local left = data.worldParts
	data.worldParts = {}
	for _, entry in left do
		if PartStash.add(data, entry, now) == "stash" then
			stored += 1
		else
			lost += 1
		end
	end
	return stored, lost
end

-- Removes lost-and-found entries that are too old. Returns how many and what they are worth at half price.
function PartStash.expire(data: Types.PlayerData, now: number): (number, number)
	local count, money = 0, 0
	if not PartStash.EXPIRE then
		return count, money
	end
	for i = #data.lostFound, 1, -1 do
		local entry = data.lostFound[i]
		if now - (entry.t or now) >= PartStash.LOST_SECONDS then
			table.remove(data.lostFound, i)
			count += 1
			money += math.floor(entry.v * PartStash.LOST_RATE)
		end
	end
	return count, money
end

-- Takes the oldest stored part, Stash first. An entry whose part is no longer in the catalog stays put.
function PartStash.take(data: Types.PlayerData): Types.PartEntry?
	for _, list in { data.stash, data.lostFound } do
		for i, entry in list do
			if PartCatalog.byId[entry.d] then
				table.remove(list, i)
				entry.t = nil
				return entry
			end
		end
	end
	return nil
end

return PartStash
