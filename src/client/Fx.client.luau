--!strict
-- Client FX event wiring (G22): plays Config/Fx presets from existing remotes, money gains, and vehicle state.
-- Adds no new remotes; lowGraphics / reducedMotion automatically scale counts inside FxPlayer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Settings = require(Shared:WaitForChild("Config"):WaitForChild("Settings"))
local FxPlayer = require(script.Parent:WaitForChild("FxPlayer"))
local Motion = require(script.Parent:WaitForChild("Motion"))

local player = Players.LocalPlayer

local function isReducedOrLow(): boolean
	return Motion.isReduced(player) or Settings.get(player, "lowGraphics") == true
end

local function findMyVehicle(): Model?
	for _, item in Workspace:GetChildren() do
		if
			item:IsA("Model")
			and item:GetAttribute("OwnerUserId") == player.UserId
			and item:GetAttribute("VehicleType") ~= nil
		then
			return item
		end
	end
	return nil
end

local function partFromInstance(obj: unknown): BasePart?
	if typeof(obj) ~= "Instance" then
		return nil
	end
	if obj:IsA("BasePart") then
		return obj
	elseif obj:IsA("Model") then
		if obj.PrimaryPart then
			return obj.PrimaryPart
		end
		return obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

-- 1. Dismantle sparks (+ light smoke on final break), debounced on rapid swings.
local lastDismantleAt = 0
Remotes.get("DismantleStep").OnClientEvent:Connect(function(payload: unknown)
	if typeof(payload) ~= "table" then
		return
	end
	local p = payload :: any
	if typeof(p.object) ~= "Instance" then
		return
	end
	local final = typeof(p.loot) == "table"
	local now = os.clock()
	local gap = if isReducedOrLow() then 0.25 else 0.12
	if not final and (now - lastDismantleAt) < gap then
		return
	end
	lastDismantleAt = now
	FxPlayer.play("sparks", p.object, { scale = if final then 1.5 else 1 })
	if final then
		FxPlayer.play("smoke", p.object, { scale = 0.7 })
	end
end)

-- 2. Celebrate -> level-up sparkle burst, debounced against rapid bursts.
local lastCelebrateFxAt = 0
Remotes.get("Celebrate").OnClientEvent:Connect(function(info: unknown)
	if typeof(info) ~= "table" then
		return
	end
	local now = os.clock()
	if (now - lastCelebrateFxAt) < 0.5 then
		return
	end
	lastCelebrateFxAt = now
	FxPlayer.play("levelUp", nil)
end)

-- 3. WinchState -> glowing tow beam between truck rear and hooked target.
Remotes.get("WinchState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		FxPlayer.clearTowBeam()
		return
	end
	local s = state :: any
	if s.active ~= true then
		FxPlayer.clearTowBeam()
		return
	end
	local vehicle = findMyVehicle()
	local truckPart = if vehicle then partFromInstance(vehicle) else nil
	local targetPart = partFromInstance(s.target)
		or partFromInstance(if vehicle then vehicle:FindFirstChild("WinchTarget") else nil)
	if truckPart and targetPart then
		local tension = (tonumber(s.tension) or 0) / 100
		FxPlayer.setTowBeam(truckPart, targetPart, tension, s.overload == true)
	else
		FxPlayer.clearTowBeam()
	end
end)

-- 4. Money gain popups from leaderstats.Money increases (throttled so rapid ticks stay tidy).
local lastMoneyPopAt = 0
local function hookLeaderstats(leaderstats: Instance)
	local money = leaderstats:WaitForChild("Money", 10)
	if not money or not money:IsA("IntValue") then
		return
	end
	local prev = money.Value
	money.Changed:Connect(function(newVal: number)
		local delta = newVal - prev
		prev = newVal
		local now = os.clock()
		local moneyGap = if isReducedOrLow() then 0.85 else 0.45
		if delta >= 1 and (now - lastMoneyPopAt) >= moneyGap then
			lastMoneyPopAt = now
			FxPlayer.play("moneyPop", nil, { amount = delta })
		end
	end)
end

local existingStats = player:FindFirstChild("leaderstats")
if existingStats then
	task.spawn(hookLeaderstats, existingStats)
else
	player.ChildAdded:Connect(function(child)
		if child.Name == "leaderstats" then
			task.spawn(hookLeaderstats, child)
		end
	end)
end

-- 5. Subtle dust & damaged-engine smoke while driving own vehicle.
task.spawn(function()
	while true do
		task.wait(0.4)
		local vehicle = findMyVehicle()
		if not vehicle or not vehicle.PrimaryPart then
			continue
		end
		local body = vehicle.PrimaryPart
		local speed = body.AssemblyLinearVelocity.Magnitude
		local inMud = vehicle:GetAttribute("InMud") == true
		if speed > 16 or (inMud and speed > 5) then
			local rear = body.Position - body.CFrame.LookVector * (body.Size.Z * 0.5)
			FxPlayer.play("dust", rear, { scale = if inMud then 1.25 else 0.85 })
		end
		local cond = vehicle:GetAttribute("Condition")
		if typeof(cond) == "number" and cond < 0.35 then
			local hood = body.Position
				+ body.CFrame.LookVector * (body.Size.Z * 0.35)
				+ Vector3.new(0, 1.5, 0)
			FxPlayer.play("smoke", hood, { scale = 0.7 })
		end
	end
end)
