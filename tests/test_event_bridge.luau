-- C115: JobService.note is the event bus; each event feeds pass XP and quest steps exactly once.
local flagOn = false
local datas, paid, sent = {}, {}, 0
local rsAttrs = {}
local xp, quest = {}, {}
local load = newServer({
	Flags = {
		enabled = function(name)
			return name == "dailyJobs" and flagOn
		end,
	},
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, kind, amount)
			table.insert(paid, { kind = kind, amount = amount })
			return true
		end,
	},
	NotifyService = { send = function() end },
	SeasonPassService = {
		addXp = function(_, e)
			table.insert(xp, e)
			return 1
		end,
	},
	QuestService = {
		note = function(_, kind, target, amount)
			table.insert(quest, kind .. ":" .. target .. ":" .. tostring(amount))
			return 1
		end,
	},
	SkillService = { note = function() end },
	Tiers = {
		of = function()
			return 0
		end,
	},
	WeatherService = {
		get = function()
			return "Clear"
		end,
	},
	Remotes = {
		get = function()
			return {
				FireClient = function()
					sent += 1
				end,
				OnServerEvent = { Connect = function() end },
			}
		end,
	},
}, {
	ReplicatedStorage = setmetatable({
		SetAttribute = function(_, k, v)
			rsAttrs[k] = v
		end,
	}, {
		-- Shared.Config.X and Shared.X resolve to module names, as in the harness.
		__index = function(_, key)
			if key == "Shared" or key == "Config" then
				return setmetatable({}, {
					__index = function(_, name)
						if name == "Config" then
							return setmetatable({}, {
								__index = function(_, n)
									return n
								end,
							})
						end
						return name
					end,
				})
			end
			return key
		end,
	}),
	Players = {
		PlayerAdded = { Connect = function() end },
		PlayerRemoving = { Connect = function() end },
	},
})
local Service = load("JobService")
local EB = load("EventBridge")
check(EB.passEvent("sell_kg") == "sale" and EB.passEvent("process") == nil, "bridge maps")
check(EB.questKind("sell_kg") == "haul" and EB.questKind("strip") == nil, "quest map")
local player: any = { UserId = 1 }
datas[player] = { stats = {}, discoveries = {} }
Service.note(player, "strip", "Door", 1)
Service.note(player, "sell_kg", "Copper", 4)
Service.note(player, "process", nil, 2)
check(#xp == 2 and xp[1] == "strip" and xp[2] == "sale", "pass xp once per event")
check(#quest == 1 and quest[1] == "haul:Copper:4", "haul note carries material and qty")
check(
	EB.passEvent("contract") == "contract" and EB.passEvent("full_load") == "full_load_sale",
	"contract and full load map"
)
check(EB.passEvent("quest_step") == "quest_step", "quest step maps")
local before = #xp
Service.note(player, "contract", nil, 1)
Service.note(player, "full_load", nil, 1)
check(
	#xp == before + 2 and xp[before + 1] == "contract" and xp[before + 2] == "full_load_sale",
	"each hook grants once"
)
-- C144: a winch recovery grants tow XP once, and nothing else
local beforeTow = #xp
Service.note(player, "recover", nil, 1)
check(#xp == beforeTow + 1 and xp[beforeTow + 1] == "tow", "recover grants tow xp once")
check(#quest == 1, "recover feeds no quest step")
-- every mapped pass key must exist in the real XP table
local SP = load("SeasonPass")
for event, key in EB.PASS do
	check(SP.XP[key] ~= nil, "pass XP key exists for " .. event)
end
