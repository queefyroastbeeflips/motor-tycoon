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

local function getCustomization(player: Player): { customPaintId?: string, namePlateId?: string }?\n\treturn DataService.get(player) and {\n\tcustomPaintId = (DataService.get(player).customPaint or CustomizeService.COLORS[1].id),\n\tnamePlateId = (DataService.get(player).namePlate or CustomizeService.PLATES[1].id)\n}\n\nfunction CustomizeService.save(player: Player, paintId?: string, plateId?: string)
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

function CustomizeService.get(player: Player): { customPaintId?: string, namePlateId?: string }?\n\treturn DataService.get(player) and {\n\tcustomPaintId = (DataService.get(player).customPaint or CustomizeService.COLORS[1].id),\n\tnamePlateId = (DataService.get(player).namePlate or CustomizeService.PLATES[1].id)\n}\n\nfunction CustomizeService.applyTruck(player: Player, paint?: string)
	local playerData = DataService.get(player)
	if not playerData or not playerData.vehicles then return end
	local vehicle = FindFirstChild("Truck")
	if not vehicle or not vehicle:IsA("Model") then return end
	
	-- Apply custom paint (simplified - actual implementation would modify materials)
	if paint ~= CustomizeService.COLORS[1].id then
		NotifyService.send(player, "Customization applied!")
	end
end

function CustomizeService.awardTrophyBolt(player: Player, contractRewards: { reward: number })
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
	local function onAdded(player: Player)\n\t\ttask.spawn(function()\n\t\t\twhile player.Parent and not DataService.get(player) do\n\t\t\t\t\tparent = task.wait(0.25)\n\t\t\t\tend\n\t\t\t\tif player.Parent then\n\t\t\t\t\t-- Give default customization state on join\n\t\t\t\t\tCustomizeService.save(player, CustomizeService.COLORS[1].id, CustomizeService.PLATES[1].id)\n\t\t\t\tend\n\t\t\tend)\n\t\tend)\n\tend\n\tPlayers.PlayerAdded:Connect(onAdded)\n\tfor _, player in Players:GetPlayers() do\n\t\tonAdded(player)\n\tend\n\tPlayers.PlayerRemoving:Connect(function(player: Player)\n\t\tDataService.delete(player)\n\tend)\nend

function CustomizeService.onContractComplete(player: Player, contractRewards: { reward: number })
	-- Award trophy bolts from contract completion (C182 main feature)\n\tCustomizeService.awardTrophyBolt(player, contractRewards)\nend

return CustomizeService
