-- V2-10: the plan picks a complete car, the price follows the ROUTES doc, and a job never duplicates or loses parts.
local on, here = true, 0
local data, near, said = nil, {}, nil
local paid = {}
local consumed = 0

local Players = {
	PlayerRemoving = {
		Connect = function() end,
	},
}
local load = newServer({
	Flags = {
		enabled = function()
			return on
		end,
	},
	RateLimit = {},
	DataService = {
		get = function()
			return data
		end,
		markDirty = function() end,
	},
	Ledger = {
		source = function(_, kind, amount)
			data.money += amount
			table.insert(paid, { kind, amount })
			return true
		end,
	},
	NotifyService = {
		send = function(_, text)
			said = text
		end,
	},
	ObjectiveService = { report = function() end },
	ProgressionService = { check = function() end },
	PartStash = {
		add = function(d, entry)
			table.insert(d.stash, entry)
		end,
	},
	PartWorldService = {
		active = function()
			return true
		end,
		near = function()
			return near
		end,
		consume = function(_, uids)
			consumed += 1
			local entries = {}
			for _, uid in uids do
				for i, c in near do
					if c.uid == uid then
						table.insert(
							entries,
							{ d = c.defId, r = c.rarity, c = c.condition, v = c.value }
						)
						table.remove(near, i)
						break
					end
				end
			end
			return true, entries
		end,
	},
}, { Players = Players })
local Restore, Catalog, Service = load("Restore"), load("PartCatalog"), load("RestoreService")

for class, needs in Restore.NEEDS do
	check(table.find(Restore.ORDER, class), class .. " is tried")
	local count = 1
	for _, need in needs do
		check(Catalog.byId[need.id] ~= nil, "known part " .. need.id)
		check(Catalog.classOf(need.id) == class, need.id .. " fits " .. class)
		count += need.count
	end
	check(count <= 12, class .. " fits the loose part cap")
end
for _, id in Restore.FRAMES do
	check(Catalog.byId[id].category == "Frame", id .. " is a frame")
end

local uid = 0
local function part(defId, rarity, condition)
	uid += 1
	return {
		uid = uid,
		defId = defId,
		rarity = rarity,
		condition = condition,
		value = Catalog.value(defId, rarity, condition),
	}
end
local function set(class, rarity, condition)
	local list = { part("pickup_frame", rarity, condition) }
	for _, need in Restore.NEEDS[class] do
		for _ = 1, need.count do
			table.insert(list, part(need.id, rarity, condition))
		end
	end
	return list
end

-- ROUTES doc: common worn is 2 stars at about double the selling price; epic is many times more.
local worn = Restore.plan(set("Sedan", 1, 2))
check(worn and worn.class == "Sedan" and worn.stars == 2, "a common worn sedan is 2 stars")
local sold = 0
for _, c in worn.chosen do
	sold += c.value
end
check(worn.price == math.floor(sold * 2.2 + 0.5), "2 stars is 2.2 times the parts")
local epic = Restore.plan(set("Sedan", 4, 3))
check(epic.stars == 4 and epic.price > worn.price * 15, "epic parts pay far more")
check(Restore.stars({ { rarity = 5, condition = 4 } }) == 5, "5 stars at most")

local rusty = set("Sedan", 1, 2)
rusty[2].condition = 1
local plan, why = Restore.plan(rusty)
check(
	plan == nil and string.find(why, "Sedan Engine", 1, true),
	"rusty parts do not count: " .. why
)
check(Restore.plan({}) == nil, "nothing makes nothing")
local noFrame = set("Compact", 1, 3)
table.remove(noFrame, 1)
plan, why = Restore.plan(noFrame)
check(plan == nil and string.find(why, "Frame", 1, true), "a frame is required: " .. why)

-- The job.
local position = setmetatable({}, {
	__sub = function()
		return { Magnitude = here }
	end,
})
local player = {
	UserId = 7,
	Character = {
		FindFirstChild = function()
			return { Position = position }
		end,
	},
}
local bench = {
	Parent = true,
	Position = position,
	GetAttribute = function()
		return 7
	end,
}
data = { money = 0, stats = { totalEarned = 0 }, stash = {} }
near = set("Sedan", 1, 2)
local total = #near
check(not Service.press(player, bench) and consumed == 0, "first press only shows the price")
check(Service.press(player, bench) and data.restore.class == "Sedan", "second press starts")
check(#data.restore.parts == total and #near == 0, "parts moved into the job")

check(Service.press(player, bench), "step starts")
check(not Service.press(player, bench), "one step at a time")
Service.tick(9)
check(data.restore.step == 0, "not done early")
here = 30
Service.tick(1)
check(
	data.restore.step == 0 and said == "Step paused. Come back and press again.",
	"walking off pauses"
)
here = 0
for _ = 1, 5 do
	check(Service.press(player, bench), "next step")
	Service.tick(10)
end
check(data.restore.step == 5, "five steps")
check(not Service.cancel(player, bench) and #data.stash == 0, "a finished car cannot be broken up")
local price = Restore.price((function()
	local out = {}
	for _, e in data.restore.parts do
		table.insert(out, { rarity = e.r, condition = e.c, value = e.v })
	end
	return out
end)())
check(Service.press(player, bench) and data.restore == nil, "sold")
check(#paid == 1 and paid[1][1] == "restore" and paid[1][2] == price, "paid once")
check(data.stats.totalEarned == price, "counted")
near = {}
check(not Service.press(player, bench) and #paid == 1, "nothing left to sell")

near = set("Compact", 1, 3)
total = #near
Service.press(player, bench)
Service.press(player, bench)
check(Service.cancel(player, bench) and data.restore == nil, "cancel")
check(#data.stash == total, "every part is back in the stash")
check(not Service.cancel(player, bench) and #data.stash == total, "no second refund")

near = set("Compact", 1, 3)
on = false
check(not Service.press(player, bench) and not Service.press(player, bench), "off does nothing")
check(data.restore == nil, "off starts nothing")
