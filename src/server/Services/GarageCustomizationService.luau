-- C182: Garage customization (paint colors, name plates, trophy bolt-ons from contracts)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Parts = require(ReplicatedStorage.Shared.Config.Parts)
local ContractService = require(script.Parent.ContractService)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local NotifyService = require(script.Parent.NotifyService)
local TrophyBolt = require(script.Parent.TrophyBolt)

local CustomizeService = {}

-- Available paint colors (expandable)
-- { id: "ColorId", name: "Name", hex: "#RRGGBB" }
CustomizeService.COLORS = {
	{ id = "Rust", name = "Rust Red", hex = { 139, 69, 19 }, displayHex = "#8B4513" },
	{ id = "Oxidized", name = "Oxidized Gray", hex = { 105, 105, 105 }, displayHex = "#696969" },
	{ id = "MatteBlack", name = "Matte Black", hex = { 47, 47, 47 }, displayHex = "#2F2F2F" },
	{ id = "PearlWhite", name = "Pearl White", hex = { 245, 245, 245 }, displayHex = "#F5F5F5" },
}

-- Name plate styles (expandable)
CustomizeService.PLATES = {
	{ id = "Steel", name = "Plain Steel", type = "flat" },
	{ id = "Redline", name = "Redline", type = "racing" },
	{ id = "Bronze", name = "Bronze Classic", type = "vintage" },
}

local function getCustomization(player)
	local data = DataService.get(player)
	if not data then return nil end
	
	return {
		customPaintId = data.customPaint or CustomizeService.COLORS[1].id,
		namePlateId = data.namePlate or CustomizeService.PLATES[1].id
	}
end

function CustomizeService.save(player, paintId, plateId)
	local data = DataService.get(player)
	if not data then return end
	
	data.customPaint = paintId and paintId ~= CustomizeService.COLORS[1].id and paintId or nil
	data.namePlate = plateId and plateId ~= CustomizeService.PLATES[1].id and plateId or nil
	
	DataService.markDirty(player)
	
	-- Apply visual changes to truck if selected
	if paintId and paintId ~= CustomizeService.COLORS[1].id then
		local playerData = DataService.get(player)
		if not playerData or not playerData.vehicles then return end
		local vehicle = FindFirstChild("Truck")
		if not vehicle or not vehicle:IsA("Model") then return end
		-- Apply custom color to truck materials (simplified - would need proper material system)
		NotifyService.send(player, "Customization saved!")
	end
end

function CustomizeService.get()
	local data = DataService.get(Players.LocalPlayer)
	if not data then return nil end
	
	return {
		customPaintId = data.customPaint or CustomizeService.COLORS[1].id,
		namePlateId = data.namePlate or CustomizeService.PLATES[1].id
	}
end

function CustomizeService.applyTruck(player, paint)
	local playerData = DataService.get(player)
	if not playerData or not playerData.vehicles then return end
	local vehicle = FindFirstChild("Truck")
	if not vehicle or not vehicle:IsA("Model") then return end
	
	-- Apply custom paint (simplified - actual implementation would modify materials)
	if paint ~= CustomizeService.COLORS[1].id then
		NotifyService.send(player, "Customization applied!")
	end
end

function CustomizeService.awardTrophyBolt(player, contractRewards)
	local data = DataService.get(player)
	if not data then return end
	
	for _, c in contractRewards do
		-- Award 5 bolts per $1000 earned (expandable scaling)
		local amount = math.floor(c.reward / 1000 * 5)
		if amount > 0 then
			TrophyBolt.award(player, amount)
			NotifyService.send(player, "Trophy Bolt: +" .. amount)
		end
	end
end

function CustomizeService.start()
	local function onAdded(player)
		task.spawn(function()
			while player.Parent and not DataService.get(player) do
				task.wait(0.25)
			end
			if player.Parent then
				-- Give default customization state on join
				CustomizeService.save(player, CustomizeService.COLORS[1].id, CustomizeService.PLATES[1].id)
			end
		end)
	end
	Players.PlayerAdded:Connect(onAdded)
	for _, player in Players:GetPlayers() do
		onAdded(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		DataService.delete(player)
	end)
end

function CustomizeService.onContractComplete(player, contractRewards)
	-- Award trophy bolts from contract completion (C182 main feature)
	CustomizeService.awardTrophyBolt(player, contractRewards)
end

return CustomizeService
