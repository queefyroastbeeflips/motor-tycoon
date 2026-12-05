--!strict
-- RestoreService (BUILD_QUEUE_V2 V2-10): the Restoration Bench. A frame and a car's parts go in, five timed steps
-- turn them into a finished car, and the Showroom buys it (Config/Restore). Flag restore plus the physical parts flags.
--   Parts are taken when the job starts and held in the profile (data.restore), so a leave or a crash keeps them.
--   Cancelling puts them in the Parts Stash. A finished car cannot be turned back into parts.
--   A step only counts while the owner stays by the bench; walking off pauses it.
-- NOT built: keeping or driving the finished car, and a second job slot.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local Restore = require(ReplicatedStorage.Shared.Config.Restore)
local Flags = require(script.Parent.Parent.Flags)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local DataService = require(script.Parent.DataService)
local Ledger = require(script.Parent.Ledger)
local NotifyService = require(script.Parent.NotifyService)
local ObjectiveService = require(script.Parent.ObjectiveService)
local PartStash = require(script.Parent.PartStash)
local PartWorldService = require(script.Parent.PartWorldService)
local ProgressionService = require(script.Parent.ProgressionService)

local RestoreService = {}

local TAG = "RestorationBench"
local PART_REACH = 14
local TRUCK_REACH = 22
local PLAYER_REACH = 16
local CONFIRM_SECONDS = 8
local TICK = 0.5

local confirming: { [Player]: { key: string, at: number } } = {}
local working: { [Player]: { bench: BasePart, left: number } } = {}

function RestoreService.active(): boolean
	return Flags.enabled("restore") and PartWorldService.active()
end

local function atBench(player: Player, bench: BasePart): boolean
	if not bench.Parent or bench:GetAttribute("OwnerUserId") ~= player.UserId then
		return false
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and (root.Position - bench.Position).Magnitude <= PLAYER_REACH
end

local function finished(job: any): boolean
	return job.step >= #Restore.STEPS
end

local function values(job: any): { { rarity: number, condition: number, value: number } }
	local out = {}
	for _, entry in job.parts do
		table.insert(out, { rarity = entry.r, condition = entry.c, value = entry.v })
	end
	return out
end

local function carName(job: any): string
	return `{Restore.stars(values(job))} star {job.class}`
end

local function start(player: Player, data: any, bench: BasePart): boolean
	local candidates = PartWorldService.near(player, bench.Position, PART_REACH, TRUCK_REACH)
	local plan, why = Restore.plan(candidates)
	if not plan then
		NotifyService.send(player, why)
		return false
	end
	local key = table.concat(plan.uids, ",")
	local asked = confirming[player]
	if not asked or asked.key ~= key or os.clock() - asked.at > CONFIRM_SECONDS then
		confirming[player] = { key = key, at = os.clock() }
		local rare = 0
		for _, part in plan.chosen do
			if part.rarity >= 3 then
				rare += 1
			end
		end
		NotifyService.send(
			player,
			`{plan.stars} star {plan.class}, sells for ${plan.price}. Uses {#plan.uids} parts`
				.. (if rare > 0 then ` ({rare} Rare or better)` else "")
				.. ". Press again to start."
		)
		return false
	end
	confirming[player] = nil
	-- Nothing yields between taking the parts and writing them into the job.
	local ok, entries = PartWorldService.consume(player, plan.uids)
	if not ok or not entries then
		NotifyService.send(player, "Those parts moved. Try again.")
		return false
	end
	data.restore = { class = plan.class, step = 0, parts = entries }
	DataService.markDirty(player)
	NotifyService.send(player, `Restoring a {plan.class}. Press to do each step.`)
	return true
end

local function sell(player: Player, data: any): boolean
	local job = data.restore
	local price = Restore.price(values(job))
	local name = carName(job)
	-- Car gone first, money second, with no yield: it cannot be sold twice.
	data.restore = nil
	Ledger.source(player, "restore", price)
	data.stats.totalEarned += price
	DataService.markDirty(player)
	ObjectiveService.report(player, "sell")
	ProgressionService.check(player)
	NotifyService.send(player, `The Showroom bought your {name} for ${price}.`)
	return true
end

-- The bench's main prompt: start a job, do the next step, or sell the finished car.
function RestoreService.press(player: Player, bench: BasePart): boolean
	local data = DataService.get(player) :: any
	if not data or not RestoreService.active() or not atBench(player, bench) then
		return false
	end
	local job = data.restore
	if not job then
		return start(player, data, bench)
	elseif finished(job) then
		return sell(player, data)
	elseif working[player] then
		return false
	end
	working[player] = { bench = bench, left = Restore.STEP_SECONDS }
	NotifyService.send(player, `{Restore.STEPS[job.step + 1]}... stay by the bench.`)
	return true
end

function RestoreService.cancel(player: Player, bench: BasePart): boolean
	local data = DataService.get(player) :: any
	if not data or not RestoreService.active() or not atBench(player, bench) then
		return false
	end
	local job = data.restore
	if not job or finished(job) then
		return false
	end
	data.restore = nil
	working[player] = nil
	for _, entry in job.parts do
		PartStash.add(data, entry, os.time())
	end
	DataService.markDirty(player)
	NotifyService.send(player, "Cancelled. Your parts are in the Parts Stash.")
	return true
end

-- Moves running steps along. Called twice a second; tests call it directly.
function RestoreService.tick(seconds: number)
	for player, work in working do
		local data = DataService.get(player) :: any
		local job = data and data.restore
		if not job or finished(job) or not RestoreService.active() then
			working[player] = nil
		elseif not atBench(player, work.bench) then
			working[player] = nil
			NotifyService.send(player, "Step paused. Come back and press again.")
		else
			work.left -= seconds
			if work.left <= 0 then
				working[player] = nil
				job.step += 1
				DataService.markDirty(player)
				NotifyService.send(
					player,
					if finished(job)
						then `Finished: a {carName(job)}. Press to sell it for ${Restore.price(
							values(job)
						)}.`
						else `{Restore.STEPS[job.step]} done ({job.step}/{#Restore.STEPS}).`
				)
			end
		end
	end
end

-- The half-built car and its label on top of the bench.
local function show(bench: BasePart, job: any, busy: boolean)
	local car = bench:FindFirstChild("RestoreCar") :: BasePart?
	if not job then
		if car then
			car:Destroy()
		end
		return
	end
	if not car then
		local made = Instance.new("Part")
		made.Name = "RestoreCar"
		made.Anchored = true
		made.CanCollide = false
		made.CanQuery = false
		made.Material = Enum.Material.Metal
		made.Size = Vector3.new(6, 3, 10)
		made.Position = bench.Position + Vector3.new(0, bench.Size.Y / 2 + 1.5, 0)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(190, 28)
		gui.StudsOffset = Vector3.new(0, 4, 0)
		gui.MaxDistance = 70
		gui.Parent = made
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 0.5
		label.BackgroundColor3 = Color3.new(0, 0, 0)
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Parent = gui
		made.Parent = bench
		car = made
	end
	local done = finished(job)
	local body = car :: BasePart
	body.Transparency = if done then 0 else 0.7 - job.step * 0.12
	body.Color = if done then Color3.fromRGB(60, 130, 220) else Color3.fromRGB(150, 150, 150)
	local gui = body:FindFirstChildOfClass("BillboardGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = if done
			then `{carName(job)} - ${Restore.price(values(job))}`
			else `{job.class} {job.step}/{#Restore.STEPS}` .. (if busy then " working" else "")
	end
end

local function prompt(
	bench: BasePart,
	name: string,
	key: Enum.KeyCode,
	offset: number,
	handler: (Player, BasePart) -> boolean
): ProximityPrompt
	local found = bench:FindFirstChild(name) :: ProximityPrompt?
	if found then
		return found
	end
	local added = Instance.new("ProximityPrompt")
	added.Name = name
	added.ObjectText = "Restoration Bench"
	added.KeyboardKeyCode = key
	added.HoldDuration = 0.6
	added.MaxActivationDistance = 12
	added.RequiresLineOfSight = false
	added.UIOffset = Vector2.new(0, offset)
	added.Parent = bench
	RateLimit.connectPrompt(added, "RestoreService." .. name, function(who: Player)
		if who.UserId ~= bench:GetAttribute("OwnerUserId") then
			NotifyService.send(who, "That's not your machine.")
			return
		end
		handler(who, bench)
		RestoreService.refresh()
	end)
	return added
end

function RestoreService.refresh()
	local on = RestoreService.active()
	-- The shop hides the bench while it could not be used.
	ReplicatedStorage:SetAttribute("RestoreActive", if on then true else nil)
	for _, bench in CollectionService:GetTagged(TAG) do
		if not bench:IsA("BasePart") then
			continue
		end
		local owner = Players:GetPlayerByUserId(bench:GetAttribute("OwnerUserId") :: number)
		local data = owner and DataService.get(owner) :: any
		if not on or not owner or not data then
			for _, name in { "RestorePrompt", "RestoreCancel", "RestoreCar" } do
				local old = bench:FindFirstChild(name)
				if old then
					old:Destroy()
				end
			end
			continue
		end
		local job = data.restore
		local main = prompt(bench, "RestorePrompt", Enum.KeyCode.R, 70, RestoreService.press)
		main.ActionText = if not job
			then "Restore a car"
			elseif finished(job) then "Sell car"
			else Restore.STEPS[job.step + 1]
		main.Enabled = working[owner] == nil
		local stop = prompt(bench, "RestoreCancel", Enum.KeyCode.T, 140, RestoreService.cancel)
		stop.ActionText = "Cancel restore"
		stop.Enabled = job ~= nil and not finished(job)
		show(bench, job, working[owner] ~= nil)
	end
end

function RestoreService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		confirming[player] = nil
		working[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(TICK)
			RestoreService.tick(TICK)
			RestoreService.refresh()
		end
	end)

	if RunService:IsStudio() then
		-- DevRestore(player, "press" | "cancel" | "skip" | "info"): the player's own bench; "skip" finishes the job.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevRestore"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, action: unknown)
			local data = DataService.get(player) :: any
			if not data then
				return
			end
			if action == "skip" and data.restore then
				data.restore.step = #Restore.STEPS
				working[player] = nil
			elseif action == "press" or action == "cancel" then
				for _, bench in CollectionService:GetTagged(TAG) do
					if bench:GetAttribute("OwnerUserId") == player.UserId then
						local run: any = if action == "press"
							then RestoreService.press
							else RestoreService.cancel
						print("[DevRestore]", action, run(player, bench :: BasePart))
						break
					end
				end
			end
			local job = data.restore
			local names = {}
			for _, entry in if job then job.parts else {} do
				table.insert(names, PartCatalog.byId[entry.d].name)
			end
			print(
				"[DevRestore] job",
				job and job.class,
				job and job.step,
				table.concat(names, ", "),
				"money",
				data.money
			)
			RestoreService.refresh()
		end)
	end
end

return RestoreService
