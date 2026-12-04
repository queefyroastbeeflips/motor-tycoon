--!strict
-- Plot permissions (BUILD_QUEUE_V2 V2-8, docs/MONEY_AND_FUN.md PP). Pure rules over the two lists saved in the
-- owner's profile. Everyone not listed is a visitor. A player is never on both lists.

local Permissions = {}

Permissions.MAX = 50 -- names per list, to keep the save small

export type Lists = { allow: { number }, deny: { number } }
export type Role = "owner" | "trusted" | "blocked" | "visitor"

function Permissions.role(lists: Lists, ownerId: number, userId: number): Role
	if userId == ownerId then
		return "owner"
	end
	if table.find(lists.deny, userId) then
		return "blocked"
	end
	if table.find(lists.allow, userId) then
		return "trusted"
	end
	return "visitor"
end

function Permissions.canUse(lists: Lists, ownerId: number, userId: number): boolean
	local role = Permissions.role(lists, ownerId, userId)
	return role == "owner" or role == "trusted"
end

local function drop(list: { number }, userId: number)
	local at = table.find(list, userId)
	if at then
		table.remove(list, at)
	end
end

-- role is "trusted", "blocked" or "visitor" (off both lists). Returns false and changes nothing when refused.
function Permissions.set(
	lists: Lists,
	ownerId: number,
	userId: number,
	role: string
): (boolean, string?)
	if userId == ownerId or userId == 0 or userId ~= math.floor(userId) then
		return false, "bad_player"
	end
	local into, outOf
	if role == "trusted" then
		into, outOf = lists.allow, lists.deny
	elseif role == "blocked" then
		into, outOf = lists.deny, lists.allow
	elseif role == "visitor" then
		drop(lists.allow, userId)
		drop(lists.deny, userId)
		return true, nil
	else
		return false, "bad_role"
	end
	if not table.find(into, userId) then
		if #into >= Permissions.MAX then
			return false, "full"
		end
		table.insert(into, userId)
	end
	drop(outOf, userId)
	return true, nil
end

-- For a point inside the square yard, the nearest point `margin` studs outside it; nil when already outside.
function Permissions.pushOut(
	x: number,
	z: number,
	minX: number,
	minZ: number,
	size: number,
	margin: number
): (number?, number?)
	local maxX, maxZ = minX + size, minZ + size
	if x < minX or x > maxX or z < minZ or z > maxZ then
		return nil, nil
	end
	local best = math.min(x - minX, maxX - x, z - minZ, maxZ - z)
	if best == x - minX then
		return minX - margin, z
	elseif best == maxX - x then
		return maxX + margin, z
	elseif best == z - minZ then
		return x, minZ - margin
	end
	return x, maxZ + margin
end

return Permissions
