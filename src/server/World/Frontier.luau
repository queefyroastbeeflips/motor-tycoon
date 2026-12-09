--!strict
-- Frontier (map lane, Q26): the server flag "frontier" is the master switch; Config/Regions.OPEN (U6) picks which areas it
-- opens (Update 1: only the Crusher Quarry), so the other barriers stay up even with the flag on.
-- Off (the release default): a "road closed" barrier stands across the first road into every area that has not passed
-- its gates (drive test, by eye, phone, Q25), and the plates in those areas are hidden. On: barriers and plates go away.
-- The secret Cold Road gets an invisible wall, so it does not give the Whiteout Valley away.
-- Studio: ServerStorage.DevFlag:Fire("frontier", true) opens it (needed for the drive tests); the flag is polled.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Flags = require(script.Parent.Parent.Flags)
local Kit = require(script.Parent.Kit)
local Plates = require(script.Parent.Plates)
local Regions = require(ReplicatedStorage.Shared.Config.Regions)
local Roads = require(ReplicatedStorage.Shared.Config.Roads)

local Frontier = {}

type Gate = { road: string, area: string, label: string?, along: number }

-- The first road into each area, and how far along it the barrier stands.
local GATES: { Gate } = {
	{ road = "QuarryRoad", area = "CrusherQuarry", label = "CRUSHER QUARRY", along = 40 },
	{ road = "FlatsRoad", area = "OldSmokey", label = "RUSTY MILE + OLD SMOKEY", along = 40 },
	{ road = "SaltRoad", area = "Dustbowl", label = "THE DUSTBOWL", along = 40 },
	{ road = "BogRoad", area = "Bogwater", label = "BOGWATER", along = 40 },
	{ road = "ColdRoad", area = "WhiteoutValley", label = nil, along = 40 },
}

local WING = 60 -- studs of fence each side of the board

local ORANGE = Color3.fromRGB(226, 112, 36)
local WHITE = Color3.fromRGB(246, 244, 238)

local function addText(board: Part, text: string)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.Parent = board
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextColor3 = WHITE
		label.TextScaled = true
		label.TextWrapped = true
		label.Font = Enum.Font.GothamBold
		label.TextStrokeColor3 = ORANGE
		label.TextStrokeTransparency = 0.7
		label.Text = text
		label.Parent = gui
		-- Room round the words, so the letters never touch the board edge (same as Props.sign).
		local inset = Instance.new("UIPadding")
		inset.PaddingTop = UDim.new(0.14, 0)
		inset.PaddingBottom = UDim.new(0.14, 0)
		inset.PaddingLeft = UDim.new(0.04, 0)
		inset.PaddingRight = UDim.new(0.04, 0)
		inset.Parent = gui
	end
end

local function buildBarrier(parent: Instance, gate: Gate): Model?
	local road
	for _, r in Roads.list do
		if r.id == gate.road then
			road = r
		end
	end
	if not road then
		return nil
	end
	local a, b = road.points[1], road.points[2]
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local dir = flat.Unit
	local at = Vector3.new(a.X, a.Y, a.Z) + dir * gate.along
	local model = Instance.new("Model")
	model.Name = "FrontierBarrier_" .. gate.road
	local width = road.width + 8
	local cf = CFrame.lookAt(at + Vector3.new(0, 4, 0), at + Vector3.new(0, 4, 0) + dir)
	local board =
		Kit.mass(model, "Board", Vector3.new(width, 8, 1.5), cf, ORANGE, Enum.Material.Metal)
	if gate.label then
		board.Color = ORANGE
		addText(board, "ROAD CLOSED\n" .. gate.label .. "\nOPENING SOON")
	else
		board.Transparency = 1 -- the secret road: an invisible wall
	end
	-- Low fence wings either side, so the closed road is not just a gate on open ground.
	for _, side in { -1, 1 } do
		local offset = side * (width / 2 + WING / 2)
		local wing = Kit.mass(
			model,
			"Wing",
			Vector3.new(WING, 3.5, 1.2),
			cf * CFrame.new(offset, -2.25, 0),
			ORANGE,
			Enum.Material.Metal
		)
		if not gate.label then
			wing.Transparency = 1
		end
	end
	model.Parent = parent
	return model
end

function Frontier.build(map: Instance)
	local folder = Kit.folder(map, "Frontier")
	local barriers: { { model: Model, area: string } } = {}
	for _, gate in GATES do
		local model = buildBarrier(folder, gate)
		if model then
			table.insert(barriers, { model = model, area = gate.area })
		end
	end

	local isOpen = Flags.enabled("frontier")
	local function apply(open: boolean)
		for _, barrier in barriers do
			barrier.model.Parent = if Regions.areaOpen(barrier.area, open) then nil else folder
		end
		Plates.setFrontierOpen(open)
		workspace:SetAttribute("FrontierOpen", open) -- the map screen reads this
		isOpen = open
	end
	apply(isOpen)

	task.spawn(function()
		while folder.Parent do
			task.wait(2)
			local now = Flags.enabled("frontier")
			if now ~= isOpen then
				apply(now)
				print("[Frontier] frontier is now " .. if now then "OPEN" else "CLOSED")
			end
		end
	end)
end

return Frontier
