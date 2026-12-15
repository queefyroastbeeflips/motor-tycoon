-- TitleService (claude C24, was untested): select validates and keeps one choice, state lists earned titles, the
-- TitleAction handler rate-limits and ignores junk. Character is nil so refreshTag returns early (no instances).
local handler: any = nil
local datas: { [any]: any } = {}
local dirty = 0
local fired: { any } = {}
local notes: { string } = {}
local allow = true
local load = newServer({
	DataService = {
		get = function(p)
			return datas[p]
		end,
		markDirty = function()
			dirty += 1
		end,
	},
	NotifyService = {
		send = function(_, m)
			table.insert(notes, m)
		end,
	},
	RateLimit = {
		allow = function()
			return allow
		end,
	},
	Remotes = {
		get = function()
			return {
				OnServerEvent = {
					Connect = function(_, fn)
						handler = fn
					end,
				},
				FireClient = function(_, _p, state)
					table.insert(fired, state)
				end,
			}
		end,
	},
	Players = {
		PlayerAdded = { Connect = function() end },
		PlayerRemoving = { Connect = function() end },
		GetPlayers = function()
			return {}
		end,
	},
	RunService = {
		IsStudio = function()
			return false
		end,
	},
}, nil)
local Service = load("TitleService")
local origSpawn = task.spawn
task.spawn = function() end
Service.start()
task.spawn = origSpawn
check(handler ~= nil, "start connects TitleAction")

local player: any = { UserId = 5, Name = "T", DisplayName = "T" }
local function fresh(stripped: number)
	datas[player] = { stats = { salvageDismantled = stripped }, discoveries = {}, unlocks = {} }
end

fresh(0)
local ok, msg = Service.select(player, "wrecker")
check(
	ok == false and string.find(msg, "Not earned") ~= nil,
	"unearned title refused with its how-to: " .. msg
)
check(
	datas[player].unlocks.title_sel_wrecker == nil and dirty == 0,
	"nothing saved for a refused title"
)
check(Service.select(player, "nope") == false, "unknown id refused")
check(
	Service.select(player, 5) == false and Service.select(player, nil) == false,
	"non-string id refused"
)
check(Service.select({ UserId = 9 }, "scrapper") == false, "player with no data refused")

fresh(150)
ok = Service.select(player, "wrecker")
check(
	ok == true and datas[player].unlocks.title_sel_wrecker == true and dirty == 1,
	"earned title selected and saved"
)
check(Service.select(player, "scrapper") == true, "can switch back")
check(
	datas[player].unlocks.title_sel_wrecker == nil
		and datas[player].unlocks.title_sel_scrapper == true,
	"only one selection is kept"
)

local state = Service.state(player)
check(
	state ~= nil and state.selected == "scrapper" and state.stripped == 150,
	"state shows selection and stats"
)
local earned: { [string]: boolean } = {}
for _, t in state.titles do
	earned[t.id] = t.earned
end
check(
	earned.scrapper == true and earned.wrecker == true and earned.demolisher == false,
	"earned flags follow the stats"
)
check(Service.state({ UserId = 9 }) == nil, "state of a player without data is nil")

-- a saved selection that is no longer earned falls back to scrapper
datas[player].unlocks = { title_sel_demolisher = true }
check(Service.state(player).selected == "scrapper", "stale selection falls back")

-- handler
fresh(150)
fired, notes = {}, {}
handler(player, "open")
check(#fired == 1 and fired[1].open == true, "open pushes state")
handler(player, "select", "wrecker")
check(
	datas[player].unlocks.title_sel_wrecker == true and #notes == 1,
	"select via the remote saves and notifies"
)
local before = #fired
handler(player, "bogus")
check(#fired == before, "unknown kind does not push")
handler(player, "select", { 1 })
check(datas[player].unlocks.title_sel_wrecker == true, "table id does not clear the selection")
allow = false
fired = {}
handler(player, "open")
check(#fired == 0, "rate-limited request is dropped")
allow = true
