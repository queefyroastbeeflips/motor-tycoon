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
Vector3.new = function()
	return any()
end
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
