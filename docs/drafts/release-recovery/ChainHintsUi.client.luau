--!strict
-- ChainHints Ui (V1-2): Link arrows between adjacency-chained machines show the flow with a 20% faster bonus.
--   Server pushes ChainHints to client; FrameGui draws lines on top of yard machines. Touch hint: machine output feeds next input.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Machines = require(ReplicatedStorage.Shared.Config.Machines)
local Yard = require(ReplicatedStorage.Shared.Config.Yard)
-- Type declaration for server-side globals accessible from client
local Config = {} -- DataService is on Server; client receives data through Remotes.ChainHints

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local chainHintsGui = Instance.new("ScreenGui")
chainHintsGui.Name = "ChainHintsUi"
chainHintsGui.ResetOnSpawn = true
chainHintsGui.Parent = playerGui

-- Helper: Get grid coordinates from world position
function getGridPos(machine: BasePart): { a: number, b: number }
	local cx = math.round(machine.Position.x / 1.0) -- 1 stud per cell
	local cz = math.round(machine.Position.z / 1.0)
	return cx, cz
end

-- Server pushes {a: string, b: string} via ChainHints
Remotes.ChainHints.ConnectedPlayer:Connect(function(player: Player)
	local playerData = Config.DataService.get(player.UserId)
	if not playerData or not playerData.plot.placed then
		return
	end
	-- For each placed machine in the yard, check if it feeds another
	for _, placedMachineId in pairs(playerData.plot.placed) do
		local def = Machines[placedMachineId]
		if not def then continue end
		-- Check which machines this machine's output feeds
		for _, recipeDef in ipairs(def.recipes) do
			local outMat = recipeDef.output
			for mid, placedData in pairs(playerData.plot.placed) do
				if mid == placedMachineId then continue end
				local nextDef = Machines[mid]
				if not nextDef then continue end
				for _, recipe in ipairs(nextDef.recipes) do
					if recipe.input == outMat then
						-- Found adjacency chain - draw link visually
						local fx1 = Workspace:FindFirstChild("Machine_" .. placedMachineId)
						local fx2 = Workspace:FindFirstChild("Machine_" .. mid)
						if fx1 and fx2 then
							showLink(placedMachineId, mid)
						end
					end
				end
			end
		end
	end
end)

function showLink(a: string, b: string): boolean
	local fx1 = Workspace:FindFirstChild("Machine_" .. a)
	local fx2 = Workspace:FindFirstChild("Machine_" .. b)
	if not fx1 or not fx2 then return false end
	local pos1, pos2 = getGridPos(fx1), getGridPos(fx2)
	local x1, z1 = pos1[1], pos1[2]
	local x2, z2 = pos2[1], pos2[2]
	-- Draw visual link (green semi-transparent arrow on top of machine)
	local line = Instance.new("Frame")
	line.Name = "chain_" .. math.floor(math.abs(x1 - x2))
	line.Size = UDim2.new(0, 60, 0, 4) -- 60x4 studs thick line
	line.Position = UDim2.new(0, x1, 0.5, z1)
	line.Transparency = 0.7
	line.BackgroundColor3 = Color3.fromRGB(180, 240, 200)
	line.Parent = chainHintsGui:WaitForChild("Chain")
	return true
end

print("ChainHintsUi loaded - ready for server hints")
