--!strict
-- CivicBoards (map lane, LANE_WORKLIST "Update 1 / Map", DETAILS_BOOK section 9, UPDATE1_SPECS U5 and U7): the
-- four leaderboard boards in Town Square and Mayor Cho's daily job board outside the Yard Office. Props only: the
-- boards are empty frames with named labels so the build lane can fill them without touching the map.
--
-- Leaderboard boards: tag "LeaderboardBoard", attribute BoardId ("Haul", "Lap", "Jump", "Collector"). Under each
-- board's SurfaceGui, Rows.Row1 .. Row10 each hold Rank, Avatar (ImageLabel), PlayerName and Value; Title and
-- Subtitle sit above. Job board: tag "JobBoard", attribute BoardId "DailyJobs", labels JobSlot1 .. JobSlot3.

local CollectionService = game:GetService("CollectionService")

local Props = require(script.Parent.Props)
local TownSquare = require(script.Parent.TownSquare)

local CivicBoards = {}

local WOOD = Color3.fromRGB(110, 78, 52)
local DARK = Color3.fromRGB(34, 38, 46)
local GOLD = Color3.fromRGB(255, 205, 60)
local PAPER = Color3.fromRGB(236, 228, 208)

CivicBoards.LEADERBOARDS = {
	{ id = "Haul", title = "HAUL OF THE WEEK", subtitle = "kg sold this week" },
	{ id = "Lap", title = "BEST LAP", subtitle = "Salvage Speedway, this week" },
	{ id = "Jump", title = "LONGEST JUMP", subtitle = "Stunt Park, this week" },
	{ id = "Collector", title = "COLLECTOR", subtitle = "Codex entries, all time" },
}
CivicBoards.BOARD_X_OFFSET = 25.5 -- east edge of the square, boards face west towards the fountain
CivicBoards.BOARD_PITCH = 9

CivicBoards.JOB_BOARD = Vector3.new(-58, 0, 0) -- west of the Yard Office, facing east (towards spawn)

local function label(
	parent: Instance,
	name: string,
	text: string,
	position: UDim2,
	size: UDim2,
	color: Color3,
	font: Enum.Font,
	align: Enum.TextXAlignment
): TextLabel
	local made = Instance.new("TextLabel")
	made.Name = name
	made.BackgroundTransparency = 1
	made.Position = position
	made.Size = size
	made.Text = text
	made.TextColor3 = color
	made.Font = font
	made.TextScaled = true
	made.TextXAlignment = align
	made.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 30
	limit.MinTextSize = 8
	limit.Parent = made
	return made
end

local function frame(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	color: Color3,
	transparency: number
): Frame
	local made = Instance.new("Frame")
	made.Name = name
	made.Position = position
	made.Size = size
	made.BackgroundColor3 = color
	made.BackgroundTransparency = transparency
	made.BorderSizePixel = 0
	made.Parent = parent
	return made
end

local function posts(parent: Instance, x: number, z: number, halfWidth: number, height: number)
	for _, dx in { -halfWidth, halfWidth } do
		Props.part(
			parent,
			"BoardPost",
			Vector3.new(0.6, height, 0.6),
			CFrame.new(x, height / 2, z + dx),
			WOOD,
			{ collide = true, query = true, material = Enum.Material.Wood }
		)
	end
end

-- One leaderboard: a dark face with a title, a subtitle and ten empty rows.
local function leaderboard(
	parent: Instance,
	board: { id: string, title: string, subtitle: string },
	z: number
)
	local c = TownSquare.CENTER
	local x = c.X + CivicBoards.BOARD_X_OFFSET
	local faceCenter = Vector3.new(x, 6.5, z)
	posts(parent, x + 0.2, z, 3.2, 11)
	local face = Props.part(
		parent,
		"LeaderboardFace_" .. board.id,
		Vector3.new(7, 9, 0.5),
		CFrame.lookAt(faceCenter, faceCenter + Vector3.new(-1, 0, 0)),
		DARK,
		{ collide = true, query = true, material = Enum.Material.SmoothPlastic }
	)
	face:SetAttribute("BoardId", board.id)
	CollectionService:AddTag(face, "LeaderboardBoard")
	Props.part(
		parent,
		"BoardRoof",
		Vector3.new(8, 0.5, 1.8),
		CFrame.new(x - 0.2, 11.3, z),
		WOOD,
		{ collide = false, query = false, material = Enum.Material.Wood }
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = face

	local root = frame(gui, "Root", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), DARK, 0)
	local edge = Instance.new("UIStroke")
	edge.Color = GOLD
	edge.Thickness = 3
	edge.Parent = root
	label(
		root,
		"Title",
		board.title,
		UDim2.fromOffset(8, 4),
		UDim2.fromOffset(264, 34),
		GOLD,
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Center
	)
	label(
		root,
		"Subtitle",
		board.subtitle,
		UDim2.fromOffset(8, 38),
		UDim2.fromOffset(264, 18),
		Color3.fromRGB(200, 205, 215),
		Enum.Font.Gotham,
		Enum.TextXAlignment.Center
	)
	local rows = frame(root, "Rows", UDim2.fromOffset(6, 60), UDim2.fromOffset(268, 296), DARK, 1)
	for i = 1, 10 do
		local row = frame(
			rows,
			"Row" .. i,
			UDim2.fromOffset(0, (i - 1) * 29.6),
			UDim2.fromOffset(268, 27),
			Color3.fromRGB(58, 64, 78),
			if i % 2 == 0 then 0.55 else 0.3
		)
		label(
			row,
			"Rank",
			tostring(i),
			UDim2.fromOffset(4, 2),
			UDim2.fromOffset(26, 23),
			if i <= 3 then GOLD else Color3.new(1, 1, 1),
			Enum.Font.GothamBlack,
			Enum.TextXAlignment.Center
		)
		local avatar = Instance.new("ImageLabel")
		avatar.Name = "Avatar"
		avatar.BackgroundColor3 = Color3.fromRGB(40, 44, 54)
		avatar.Position = UDim2.fromOffset(34, 2)
		avatar.Size = UDim2.fromOffset(23, 23)
		avatar.Image = ""
		avatar.Parent = row
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = avatar
		label(
			row,
			"PlayerName",
			"---",
			UDim2.fromOffset(62, 2),
			UDim2.fromOffset(118, 23),
			Color3.new(1, 1, 1),
			Enum.Font.GothamBold,
			Enum.TextXAlignment.Left
		)
		label(
			row,
			"Value",
			"",
			UDim2.fromOffset(182, 2),
			UDim2.fromOffset(82, 23),
			GOLD,
			Enum.Font.GothamBold,
			Enum.TextXAlignment.Right
		)
	end
end

-- Mayor Cho's job board: three paper slots on a wooden board with a roof, outside the Yard Office.
local function jobBoard(parent: Instance)
	local at = CivicBoards.JOB_BOARD
	posts(parent, at.X, at.Z, 4.8, 9.5)
	local faceCenter = Vector3.new(at.X + 0.1, 6, at.Z)
	local face = Props.part(
		parent,
		"JobBoardFace",
		Vector3.new(10, 6, 0.5),
		CFrame.lookAt(faceCenter, faceCenter + Vector3.new(1, 0, 0)),
		Color3.fromRGB(150, 118, 80),
		{ collide = true, query = true, material = Enum.Material.Wood }
	)
	face:SetAttribute("BoardId", "DailyJobs")
	CollectionService:AddTag(face, "JobBoard")
	Props.part(
		parent,
		"JobBoardRoof",
		Vector3.new(1.8, 0.5, 11),
		CFrame.new(at.X + 0.1, 9.5, at.Z),
		DARK,
		{ collide = false, query = false, material = Enum.Material.Metal }
	)

	local gui = Instance.new("SurfaceGui")
	gui.Name = "Board"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = face
	local root = frame(
		gui,
		"Root",
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 1),
		Color3.fromRGB(150, 118, 80),
		1
	)
	label(
		root,
		"Title",
		"DAILY JOBS",
		UDim2.fromOffset(10, 6),
		UDim2.fromOffset(380, 44),
		Color3.fromRGB(40, 30, 20),
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Center
	)
	label(
		root,
		"Subtitle",
		"Mayor Delphine Cho's board",
		UDim2.fromOffset(10, 50),
		UDim2.fromOffset(380, 22),
		Color3.fromRGB(70, 52, 34),
		Enum.Font.Gotham,
		Enum.TextXAlignment.Center
	)
	for i = 1, 3 do
		local slot = frame(
			root,
			"Slot" .. i,
			UDim2.fromOffset(10 + (i - 1) * 128, 84),
			UDim2.fromOffset(120, 140),
			PAPER,
			0
		)
		local pin = Instance.new("UICorner")
		pin.CornerRadius = UDim.new(0, 4)
		pin.Parent = slot
		label(
			slot,
			"JobSlot" .. i,
			"Job " .. i .. "\ncoming soon",
			UDim2.fromOffset(6, 8),
			UDim2.fromOffset(108, 124),
			Color3.fromRGB(50, 40, 30),
			Enum.Font.GothamBold,
			Enum.TextXAlignment.Center
		)
	end
end

function CivicBoards.build(map: Instance)
	local props = map:FindFirstChild("Props") :: Instance
	local c = TownSquare.CENTER
	for index, board in CivicBoards.LEADERBOARDS do
		local z = c.Z + (index - 2.5) * CivicBoards.BOARD_PITCH
		leaderboard(props, board, z)
	end
	jobBoard(props)
end

return CivicBoards
