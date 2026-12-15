-- ShowroomService display/takeBack rules (claude C38): shelf range, one item per shelf, best rare first, round trip.
local data: any = nil
local sent: { string } = {}
local held: { [string]: number } = {}
local load = newServer({
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	TruckStock = {
		count = function(_, _, id)
			return held[id] or 0
		end,
		take = function(_, _, id, n)
			held[id] = (held[id] or 0) - n
		end,
	},
	NotifyService = {
		send = function(_, msg)
			table.insert(sent, msg)
		end,
	},
	PlotService = {},
	RateLimit = {
		allow = function()
			return true
		end,
	},
}, nil)
local S = load("ShowroomService")
local Materials = load("Materials")
S.refresh = function() end
local player: any = {}

local rares: { { id: string, value: number } } = {}
for id, m in Materials do
	if m.rare then
		table.insert(rares, { id = id, value = m.rawValue })
	end
end
table.sort(rares, function(a, b)
	return a.value > b.value
end)
check(#rares >= 2 and rares[1].value > rares[2].value, "two rares with different values exist")
local top, second = rares[1].id, rares[2].id

data = { discoveries = {}, inventory = {} }
for _, n in { 0, -1, S.SHELVES + 1 } do
	check(S.display(player, n) == false, "shelf " .. n .. " is out of range")
end
check(S.display(player, 1) == false and #sent == 1, "no rares: refused with a message")
held[second] = 1
held[top] = 1
held["Scrap"] = 50
check(S.display(player, 1) == true, "display works")
check(S.onShelf(data.discoveries, 1) == top, "most valuable rare goes on the shelf")
check(held[top] == 0 and held[second] == 1 and held["Scrap"] == 50, "one item taken, nothing else")
check(S.display(player, 1) == false and held[second] == 1, "a full shelf refuses and takes nothing")
check(
	S.display(player, 2) == true and S.onShelf(data.discoveries, 2) == second,
	"next shelf takes the next rare"
)
check(S.takeBack(player, 3) == false, "empty shelf: nothing to take back")
check(
	S.takeBack(player, 1) == true
		and data.inventory[top] == 1
		and S.onShelf(data.discoveries, 1) == nil,
	"take back returns it to inventory"
)
check(
	S.takeBack(player, 1) == false and data.inventory[top] == 1,
	"no duplicate on second take back"
)
data = nil
check(S.display(player, 1) == false and S.takeBack(player, 1) == false, "no data: both refused")
