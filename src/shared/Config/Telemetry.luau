--!strict
-- Funnel telemetry event table (claude C18, docs/DESIGN/TELEMETRY.md). Pure data and one validator; nothing here
-- sends anything. A server-side logger would call Telemetry.build(name, payload) and drop the result if nil.
-- Privacy: no names, no chat text, no UserId in payloads. Only a per-session id and coarse numbers.

export type FieldKind = "number" | "string" | "boolean"
export type EventDef = {
	fields: { [string]: FieldKind },
	oncePerPlayer: boolean, -- true: the funnel step is logged the first time only
	maxPerSession: number, -- hard cap so a bug cannot flood analytics
}

local Telemetry = {}

Telemetry.MAX_STRING = 32 -- ids only (region, vehicle, tool); longer strings are refused

Telemetry.EVENTS = {
	sessionStart = {
		fields = { tier = "number", isNew = "boolean" },
		oncePerPlayer = false,
		maxPerSession = 1,
	},
	firstDismantle = {
		fields = { objectId = "string", secondsIn = "number" },
		oncePerPlayer = true,
		maxPerSession = 1,
	},
	firstHaul = {
		fields = { region = "string", secondsIn = "number" },
		oncePerPlayer = true,
		maxPerSession = 1,
	},
	firstSale = {
		fields = { coins = "number", secondsIn = "number" },
		oncePerPlayer = true,
		maxPerSession = 1,
	},
	firstMachine = {
		fields = { machineId = "string", secondsIn = "number" },
		oncePerPlayer = true,
		maxPerSession = 1,
	},
	tierUp = {
		fields = { tier = "number", hoursPlayed = "number" },
		oncePerPlayer = false,
		maxPerSession = 6,
	},
	vehicleBought = {
		fields = { vehicleId = "string", tier = "number" },
		oncePerPlayer = false,
		maxPerSession = 10,
	},
	contractDone = { fields = { tier = "number" }, oncePerPlayer = false, maxPerSession = 50 },
	walletJump = {
		fields = { coins = "number" },
		oncePerPlayer = false,
		maxPerSession = 5,
	},
	saveFailed = {
		fields = { attempts = "number", onRelease = "boolean" },
		oncePerPlayer = false,
		maxPerSession = 5,
	},
	passClaim = {
		fields = { level = "number", premium = "boolean" },
		oncePerPlayer = false,
		maxPerSession = 40,
	},
	crewHire = { fields = { crew = "number" }, oncePerPlayer = false, maxPerSession = 10 },
	questDone = { fields = { questId = "string" }, oncePerPlayer = false, maxPerSession = 20 },
	sessionEnd = {
		fields = { minutes = "number", tier = "number", reason = "string" },
		oncePerPlayer = false,
		maxPerSession = 1,
	},
} :: { [string]: EventDef }

-- The ordered onboarding funnel, in the order a new player should hit the steps.
Telemetry.FUNNEL = {
	"sessionStart",
	"firstDismantle",
	"firstHaul",
	"firstSale",
	"firstMachine",
	"tierUp",
} :: { string }

local BANNED = { "name", "displayname", "userid", "username", "chat", "message", "text", "email" }

-- Returns a clean copy of the payload (only declared fields, right types, finite numbers, short strings),
-- or nil plus a reason when the event is unknown or a required field is missing or wrong.
function Telemetry.build(name: any, payload: any): ({ [string]: any }?, string?)
	if type(name) ~= "string" then
		return nil, "name"
	end
	local def = Telemetry.EVENTS[name]
	if not def then
		return nil, "unknown event"
	end
	if type(payload) ~= "table" then
		return nil, "payload"
	end
	local out: { [string]: any } = {}
	for key, kind in def.fields do
		local v = (payload :: any)[key]
		if type(v) ~= kind then
			return nil, "field " .. key
		end
		if kind == "number" then
			if v ~= v or v == math.huge or v == -math.huge then
				return nil, "field " .. key
			end
		elseif kind == "string" then
			if #v == 0 or #v > Telemetry.MAX_STRING then
				return nil, "field " .. key
			end
		end
		out[key] = v
	end
	return out
end

-- True when no declared field name looks like personal data (used by the test).
function Telemetry.privacyClean(): boolean
	for _, def in Telemetry.EVENTS do
		for key in def.fields do
			local lower = string.lower(key)
			for _, bad in BANNED do
				if string.find(lower, bad, 1, true) then
					return false
				end
			end
		end
	end
	return true
end

return Telemetry
