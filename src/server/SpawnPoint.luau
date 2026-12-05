--!strict
-- Where players appear: south of HubStreet, facing north at the shop signs. The old spawn at the origin was just
-- behind the Local Scrap Dealer building, which hid the stands from a new player.

local Workspace = game:GetService("Workspace")

local SpawnPoint = {}

local AT = Vector3.new(-14, 0, -68)
local SIZE = Vector3.new(8, 0.4, 8)

function SpawnPoint.place()
	local pads: { SpawnLocation } = {}
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			table.insert(pads, child)
		end
	end
	if #pads == 0 then
		local made = Instance.new("SpawnLocation")
		made.Name = "SpawnLocation"
		made.Parent = Workspace
		table.insert(pads, made)
	end
	for _, pad in pads do
		pad.Anchored = true
		pad.Neutral = true
		pad.Duration = 0
		pad.Size = SIZE
		pad.Material = Enum.Material.Concrete
		pad.Color = Color3.fromRGB(172, 172, 168)
		-- A character faces the pad's front; half a turn points it north (+Z).
		pad.CFrame = CFrame.new(AT + Vector3.new(0, SIZE.Y / 2, 0)) * CFrame.Angles(0, math.pi, 0)
		for _, decal in pad:GetChildren() do
			if decal:IsA("Decal") then
				decal:Destroy()
			end
		end
	end
end

return SpawnPoint
