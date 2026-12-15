--!strict
-- TelemetryService (C81, flag telemetry, LOG ONLY): turns a gameplay event into one print line plus a small in-memory
-- list. No network, no UserId, no name. A failure here must never block gameplay or a save, so every caller wraps
-- TelemetryService.report in a pcall (see TelemetryService.safe).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Flags = require(script.Parent.Parent.Flags)
local Telemetry = require(ReplicatedStorage.Shared.Config.Telemetry)

local TelemetryService = {}

TelemetryService.events = {} :: { { name: string, payload: { [string]: any }, at: number } }
local MAX_KEPT = 300
local counts: { [Instance]: { [string]: number } } = {}
local joined: { [Instance]: number } = {}

function TelemetryService.joined(player: Instance, now: number)
	joined[player] = now
	counts[player] = {}
end

function TelemetryService.left(player: Instance)
	joined[player] = nil
	counts[player] = nil
end

function TelemetryService.secondsIn(player: Instance, now: number): number
	return math.max(0, now - (joined[player] or now))
end

-- Returns true when a line was written.
function TelemetryService.report(
	player: Instance,
	name: string,
	payload: { [string]: any }
): boolean
	if not Flags.enabled("telemetry") then
		return false
	end
	local def = Telemetry.EVENTS[name]
	local built = Telemetry.build(name, payload)
	if not def or not built then
		return false
	end
	local mine = counts[player]
	if not mine then
		mine = {}
		counts[player] = mine
	end
	local n = mine[name] or 0
	if n >= def.maxPerSession then
		return false
	end
	mine[name] = n + 1
	local parts = {}
	for k, v in built do
		table.insert(parts, k .. "=" .. tostring(v))
	end
	table.sort(parts)
	print("[Telemetry] " .. name .. " " .. table.concat(parts, " "))
	table.insert(TelemetryService.events, { name = name, payload = built, at = os.time() })
	if #TelemetryService.events > MAX_KEPT then
		table.remove(TelemetryService.events, 1)
	end
	return true
end

-- For callers in other services: never throws.
function TelemetryService.safe(player: Instance, name: string, payload: { [string]: any })
	pcall(TelemetryService.report, player, name, payload)
end

return TelemetryService
