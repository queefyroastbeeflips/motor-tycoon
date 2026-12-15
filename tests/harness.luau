-- ---- fake Roblox, shared by every test ----
-- `any` absorbs every Roblox object a module touches but the test does not care about.
local any
local meta = {}
meta.__index = function(self, key)
	local v = setmetatable({}, meta)
	rawset(self, key, v)
	return v
end
meta.__call = function()
	return setmetatable({}, meta)
end
meta.__iter = function() -- a made-up Roblox object has no children
	return next, {}
end
for _, op in { "__add", "__sub", "__mul", "__div" } do
	meta[op] = function()
		return setmetatable({}, meta)
	end
end
any = function()
	return setmetatable({}, meta)
end

Instance = any()
Instance.new = function()
	local o = any()
	return o
end
Vector3, Vector2, CFrame, Color3, UDim2, UDim, Enum, PhysicalProperties =
	any(), any(), any(), any(), any(), any(), any(), any()
-- Numeric Vector3: enough for road and distance math. Anything else a module reads still falls back to `any`.
local V3 = {}
local function vec(x: number, y: number, z: number): any
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
local function scale(a: any, b: any, op: (number, number) -> number): any
	if type(b) == "number" then
		return vec(op(a.X, b), op(a.Y, b), op(a.Z, b))
	end
	if type(a) == "number" then
		return vec(op(a, b.X), op(a, b.Y), op(a, b.Z))
	end
	return vec(op(a.X, b.X), op(a.Y, b.Y), op(a.Z, b.Z))
end
V3.__add = function(a, b)
	return scale(a, b, function(l, r)
		return l + r
	end)
end
V3.__sub = function(a, b)
	return scale(a, b, function(l, r)
		return l - r
	end)
end
V3.__mul = function(a, b)
	return scale(a, b, function(l, r)
		return l * r
	end)
end
V3.__div = function(a, b)
	return scale(a, b, function(l, r)
		return l / r
	end)
end
V3.__unm = function(a)
	return vec(-a.X, -a.Y, -a.Z)
end
V3.__eq = function(a, b)
	return a.X == b.X and a.Y == b.Y and a.Z == b.Z
end
V3.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
	elseif key == "Unit" then
		local m = self.Magnitude
		if m == 0 then
			return vec(0, 0, 0)
		end
		return vec(self.X / m, self.Y / m, self.Z / m)
	elseif key == "Dot" then
		return function(a: any, b: any)
			return a.X * b.X + a.Y * b.Y + a.Z * b.Z
		end
	elseif key == "Cross" then
		return function(a: any, b: any)
			return vec(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
		end
	elseif key == "Lerp" then
		return function(a: any, b: any, t: number)
			return vec(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
		end
	end
	local v = any()
	rawset(self, key, v)
	return v
end
Vector3.new = function(x: number?, y: number?, z: number?)
	return vec(x or 0, y or 0, z or 0)
end
Vector3.zero = vec(0, 0, 0)
warn = function(...) end

-- Spawned loops never run by themselves: tests drive the module through its own functions.
local spawned = {}
task = {
	spawn = function(f, ...)
		table.insert(spawned, { f, { ... } })
	end,
	delay = function() end,
	defer = function(f, ...)
		f(...)
	end,
	wait = function() end,
}

local function signal()
	local handlers = {}
	return {
		Connect = function(_, f)
			table.insert(handlers, f)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, f in handlers do
				f(...)
			end
		end,
	}
end

-- Returns a fresh "server": real modules, except the names given in `fakes`.
local function newServer(fakes, services, jobId)
	local cache = {}
	local function load(name)
		if fakes[name] ~= nil then
			return fakes[name]
		end
		if cache[name] == nil then
			assert(SOURCES[name], "no module " .. tostring(name))
			local script = any()
			-- script.Parent.X, script.Parent.Parent.Util.X and so on all resolve to the module name X.
			local function path()
				return setmetatable({}, {
					__index = function(_, key)
						if
							key == "Parent"
							or key == "Util"
							or key == "Services"
							or key == "Config"
							or key == "Shared"
						then
							return path()
						end
						if key == "WaitForChild" then
							return function(parent, child)
								return (parent :: any)[child]
							end
						end
						return key
					end,
				})
			end
			script = path()
			local game = {
				JobId = jobId or "job-test",
				GameId = 1,
				PlaceId = 1,
				ReplicatedStorage = path(),
				GetService = function(_, service)
					if services and services[service] then
						return services[service]
					end
					if service == "ReplicatedStorage" then
						return path()
					end
					return any()
				end,
				BindToClose = function() end,
			}
			cache[name] = SOURCES[name](load, game, script)
		end
		return cache[name]
	end
	return load
end

local function check(cond, what)
	if not cond then
		error("check failed: " .. what, 2)
	end
end
-- ---- end of harness ----
