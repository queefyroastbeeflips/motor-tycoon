--!strict
-- ShowroomService (planner K part 2): a Showroom Wall along the west edge of every yard with SHELVES
-- display slots for rare finds. Owner-only prompts: "Display" moves one rare item (the most valuable one
-- the player holds) from the inventory onto the shelf; "Take back" returns it. Display only: a shelved
-- item cannot be sold or pressed. Saved as discoveries["shelf_<n>_<materialId>"] = true (no schema change).
-- The wall is world geometry, so visitors see it too.

local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Materials = require(game.ReplicatedStorage.Shared.Config.Materials)
local DataService = require(script.Parent.DataService)
local TruckStock = require(script.Parent.TruckStock)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local NotifyService = require(script.Parent.NotifyService)
local PlotService = require(script.Parent.PlotService)

local ShowroomService = {}

ShowroomService.SHELVES = 4
local SPACING = 9 -- studs between shelves along the wall

local LOOK: { [string]: { color: Color3, neon: boolean } } = {
	ChromeTrim = { color = Color3.fromRGB(215, 220, 230), neon = false },
	GoldWire = { color = Color3.fromRGB(230, 185, 60), neon = false },
	VintageBadge = { color = Color3.fromRGB(170, 110, 60), neon = false },
	SpectralChrome = { color = Color3.fromRGB(150, 230, 255), neon = true },
}

local function shelfKey(n: number, materialId: string): string
	return string.format("shelf_%d_%s", n, materialId)
end

-- The material on shelf n, or nil.
function ShowroomService.onShelf(discoveries: { [string]: boolean }, n: number): string?
	local prefix = string.format("shelf_%d_", n)
	for key, on in discoveries do
		if on and string.sub(key, 1, #prefix) == prefix then
			return string.sub(key, #prefix + 1)
		end
	end
	return nil
end

-- Most valuable rare material the player holds, or nil.
local function bestRare(inventory: { [string]: number }): string?
	local best: string? = nil
	local bestValue = -1
	for id, qty in inventory do
		local m = Materials[id]
		if m and m.rare and qty > 0 and m.rawValue > bestValue then
			best, bestValue = id, m.rawValue
		end
	end
	return best
end

function ShowroomService.display(player: Player, n: number): boolean
	local data = DataService.get(player)
	if not data or n < 1 or n > ShowroomService.SHELVES then
		return false
	end
	if ShowroomService.onShelf(data.discoveries, n) then
		return false
	end
	local held: { [string]: number } = {} -- hands and parked truck
	for materialId in Materials do
		held[materialId] = TruckStock.count(player, data, materialId)
	end
	local id = bestRare(held)
	if not id then
		NotifyService.send(player, "You have no rare finds to display.")
		return false
	end
	TruckStock.take(player, data, id, 1)
	data.discoveries[shelfKey(n, id)] = true
	DataService.markDirty(player)
	NotifyService.send(player, Materials[id].displayName .. " is now on display.")
	ShowroomService.refresh(player)
	return true
end

function ShowroomService.takeBack(player: Player, n: number): boolean
	local data = DataService.get(player)
	if not data then
		return false
	end
	local id = ShowroomService.onShelf(data.discoveries, n)
	if not id then
		return false
	end
	data.discoveries[shelfKey(n, id)] = nil
	data.inventory[id] = (data.inventory[id] or 0) + 1
	DataService.markDirty(player)
	NotifyService.send(player, Materials[id].displayName .. " returned to your inventory.")
	ShowroomService.refresh(player)
	return true
end

local function label(part: BasePart, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(140, 30)
	gui.StudsOffset = Vector3.new(0, 2.2, 0)
	gui.MaxDistance = 60
	gui.Parent = part
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 0.4
	t.BackgroundColor3 = Color3.new(0, 0, 0)
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.Text = text
	t.Parent = gui
end

-- Rebuilds the wall for this player's yard from saved shelf keys.
function ShowroomService.refresh(player: Player)
	local state = PlotService.get(player)
	local data = DataService.get(player)
	if not state or not data then
		return
	end
	local old = state.model:FindFirstChild("ShowroomWall")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "ShowroomWall"
	local x = state.origin.X - 2.5
	local z0 = state.origin.Z + 10
	local back = Instance.new("Part")
	back.Name = "Backboard"
	back.Anchored = true
	back.Size = Vector3.new(0.6, 7, SPACING * ShowroomService.SHELVES)
	back.Position = Vector3.new(x - 1.2, 3.5, z0 + SPACING * (ShowroomService.SHELVES - 1) / 2)
	back.Color = Color3.fromRGB(70, 55, 45)
	back.Material = Enum.Material.WoodPlanks
	back.Parent = folder
	label(back, "Showroom")
	for n = 1, ShowroomService.SHELVES do
		local z = z0 + (n - 1) * SPACING
		local shelf = Instance.new("Part")
		shelf.Name = "Shelf" .. n
		shelf.Anchored = true
		shelf.Size = Vector3.new(2.2, 0.4, 6)
		shelf.Position = Vector3.new(x, 3, z)
		shelf.Color = Color3.fromRGB(120, 90, 60)
		shelf.Material = Enum.Material.Wood
		shelf.Parent = folder
		local id = ShowroomService.onShelf(data.discoveries, n)
		local prompt = Instance.new("ProximityPrompt")
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 9
		prompt.RequiresLineOfSight = false
		prompt.ObjectText = "Showroom shelf " .. n
		prompt.ActionText = if id then "Take back" else "Display rare"
		prompt.Parent = shelf
		RateLimit.connectPrompt(prompt, "ShowroomService.prompt", function(who: Player)
			if who ~= player then
				return -- only the owner can change the shelves
			end
			if ShowroomService.onShelf((DataService.get(player) or data).discoveries, n) then
				ShowroomService.takeBack(player, n)
			else
				ShowroomService.display(player, n)
			end
		end)
		if id then
			local look = LOOK[id] or { color = Color3.new(1, 1, 1), neon = false }
			local item = Instance.new("Part")
			item.Name = "Item_" .. id
			item.Anchored = true
			item.CanCollide = false
			item.Size = Vector3.new(1.4, 1.4, 1.4)
			item.CFrame = CFrame.new(x, 4, z) * CFrame.Angles(0, math.rad(45), math.rad(20))
			item.Color = look.color
			item.Material = if look.neon then Enum.Material.Neon else Enum.Material.Metal
			item.Parent = folder
			label(item, Materials[id].displayName)
		end
	end
	folder.Parent = state.model
end

function ShowroomService.start()
	PlotService.claimed.Event:Connect(function(player: Player)
		ShowroomService.refresh(player)
	end)
	-- Yards claimed before this service started.
	for _, player in game:GetService("Players"):GetPlayers() do
		if PlotService.get(player) then
			ShowroomService.refresh(player)
		end
	end
	if RunService:IsStudio() then
		-- DevShowroom(player, action, n): "display" n | "take" n | "info".
		local dev = Instance.new("BindableEvent")
		dev.Name = "DevShowroom"
		dev.Parent = ServerStorage
		dev.Event:Connect(function(player: Player, action: string, n: number?)
			local ok = nil
			if action == "display" then
				ok = ShowroomService.display(player, n or 1)
			elseif action == "take" then
				ok = ShowroomService.takeBack(player, n or 1)
			end
			local data = DataService.get(player)
			local shelves = {}
			for i = 1, ShowroomService.SHELVES do
				shelves[i] = data and ShowroomService.onShelf(data.discoveries, i) or "-"
			end
			print("[DevShowroom]", action, n, "ok", ok, "shelves", table.concat(shelves, ","))
		end)
	end
end

return ShowroomService
