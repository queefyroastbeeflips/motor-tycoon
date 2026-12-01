--!strict
-- Validate (planner E2): small checks for remote arguments. Remotes carry intent only, so every argument is
-- checked before it reaches a service. All return the clean value or nil.

local Validate = {}

-- A finite number (not NaN, not +-inf) inside [min, max]; integer-only when `integer` is true.
function Validate.number(x: unknown, min: number, max: number, integer: boolean?): number?
	if typeof(x) ~= "number" then
		return nil
	end
	local n = x :: number
	if n ~= n or n == math.huge or n == -math.huge then
		return nil
	end
	if n < min or n > max then
		return nil
	end
	if integer and n ~= math.floor(n) then
		return nil
	end
	return n
end

-- A short string that is a key of `whitelist` (e.g. a config table).
function Validate.key(x: unknown, whitelist: { [string]: any }): string?
	if typeof(x) ~= "string" then
		return nil
	end
	local s = x :: string
	if #s == 0 or #s > 64 then
		return nil
	end
	if whitelist[s] == nil then
		return nil
	end
	return s
end

-- A real Instance that is a descendant of `ancestor`.
function Validate.instanceIn(x: unknown, ancestor: Instance): Instance?
	if typeof(x) ~= "Instance" then
		return nil
	end
	local inst = x :: Instance
	if not inst:IsDescendantOf(ancestor) then
		return nil
	end
	return inst
end

return Validate
