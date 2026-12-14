-- Build mode (V2-9): the Build button shows while the server says building is on. Pick a piece, aim, place it, or
-- switch to Remove and pick one up. The server checks every request; the ghost here only previews it.
--   Mouse: click places, R turns, V changes level, X remove mode, B leaves.
--   "More" swaps between the two pages of pieces. Window, door and garage show only when car parts are on.
--   Touch: tap to aim, then press Place. Gamepad: A place, B leave, R1 turn, L1 level, Y next piece.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Build = require(Config:WaitForChild("Build"))
local Materials = require(Config:WaitForChild("Materials"))
local Yard = require(Config:WaitForChild("Yard"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local UiTheme = require(script.Parent:WaitForChild("UiTheme"))
local PlacementPreview = require(script.Parent:WaitForChild("PlacementPreview"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "BuildUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = playerGui
UiKit.enforce(gui)

local function button(parent: Instance, value: string, color: Color3): TextButton
	local made = Instance.new("TextButton")
	made.TextScaled = true
	made.Text = value
	UiTheme.styleButton(made, "secondary")
	made.BackgroundColor3 = color
	made.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 16
	limit.Parent = made
	return made
end

local GREY = UiTheme.COLOR.CardBg
local GREEN = UiTheme.COLOR.Primary

local entryGui = Instance.new("ScreenGui")
entryGui.Name = "BuildEntry"
entryGui.ResetOnSpawn = false
entryGui.Enabled = false
local open = button(entryGui, "Build", UiTheme.COLOR.Orange)
open.Name = "BuildButton"
open.Size = UDim2.fromOffset(100, 44)
open.Visible = false
entryGui.Parent = playerGui

local bar = Instance.new("Frame")
bar.Name = "BuildToolbar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -10)
bar.Size = UDim2.new(0.96, 0, 0, 134)
bar.Visible = false
UiTheme.stylePanel(bar, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.06 })
bar.Parent = gui
local barLimit = Instance.new("UISizeConstraint")
barLimit.Parent = bar

UiKit.watchViewport(function(viewport)
	local compact = UserInputService.TouchEnabled and viewport.Y < 500
	barLimit.MaxSize = Vector2.new(if compact then 480 else 600, 134)
end)

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -20, 0, 22)
hint.Position = UDim2.fromOffset(10, 6)
hint.BackgroundTransparency = 1
hint.TextColor3 = UiTheme.COLOR.TextSecondary
hint.TextScaled = true
hint.Font = UiTheme.FONT.Body
UiTheme.markStyled(hint)
hint.Parent = bar
local hintLimit = Instance.new("UITextSizeConstraint")
hintLimit.MaxTextSize = 13
hintLimit.Parent = hint

local function row(y: number): Frame
	local made = Instance.new("Frame")
	made.Size = UDim2.new(1, -16, 0, 46)
	made.Position = UDim2.fromOffset(8, y)
	made.BackgroundTransparency = 1
	UiTheme.markStyled(made)
	made.Parent = bar
	return made
end
local pieceRow, actionRow = row(31), row(82)

-- Buttons share a row equally.
local function slot(made: TextButton, index: number, count: number)
	made.Size = UDim2.new(1 / count, -4, 1, 0)
	made.Position = UDim2.new((index - 1) / count, 2, 0, 0)
end

local selected = 1
local removing = false
local level = 0
local turn = 0
local building = false
local touchPoint: Vector2? = nil
local target: Build.Piece? = nil
local priorPromptEnabled: boolean? = nil
local touchStarts: { [InputObject]: Vector3 } = {}
local piecesFolder: Instance? = nil
local pieceConnections: { RBXScriptConnection } = {}
local occupiedCells: { [string]: boolean }? = nil
local doomed: Model? = nil
local ghosts: { BasePart } = {}
local PAGE = 5
local page = 1

local mark = Instance.new("Highlight")
mark.FillColor = Color3.fromRGB(230, 70, 70)
mark.Enabled = false
mark.Parent = gui

local pieceButtons: { TextButton } = {}
local moreButton = button(pieceRow, "More", Color3.fromRGB(70, 90, 160))
local removeButton = button(pieceRow, "Remove", GREY)

local turnButton = button(actionRow, "Turn", Color3.fromRGB(70, 90, 160))
local levelButton = button(actionRow, "Level 1", Color3.fromRGB(70, 90, 160))
local placeButton = button(actionRow, "Place", GREEN)
local doneButton = button(actionRow, "Done", Color3.fromRGB(150, 50, 50))
for index, made in { turnButton, levelButton, placeButton, doneButton } do
	slot(made, index, 4)
end

local function costText(cost: { [string]: number }): string
	local out = {}
	for materialId, qty in cost do
		table.insert(out, qty .. " " .. Materials[materialId].displayName)
	end
	table.sort(out)
	return table.concat(out, " + ")
end

local function needText(def: Build.Def): string
	local text = costText(def.cost)
	if def.part then
		text = if text == "" then def.part.text else text .. " + " .. def.part.text
	end
	return text
end

local function offered(def: Build.Def): boolean
	return def.part == nil or player:GetAttribute("BuildParts") == true
end

local function inputMode(): string
	local last = UserInputService:GetLastInputType()
	if last == Enum.UserInputType.Touch then
		return "touch"
	elseif string.sub(last.Name, 1, 7) == "Gamepad" then
		return "gamepad"
	end
	return "mouse"
end

local function clearBoxes()
	for _, part in ghosts do
		part:Destroy()
	end
	table.clear(ghosts)
end

local function refresh()
	local shown: { number } = {}
	for index, def in Build.LIST do
		local here = offered(def) and math.ceil(index / PAGE) == page
		pieceButtons[index].Visible = here
		if here then
			table.insert(shown, index)
		end
	end
	local count = #shown + 2
	for position, index in shown do
		slot(pieceButtons[index], position, count)
	end
	slot(moreButton, count - 1, count)
	slot(removeButton, count, count)
	for index, made in pieceButtons do
		made.BackgroundColor3 = if not removing and index == selected then GREEN else GREY
	end
	removeButton.BackgroundColor3 = if removing then Color3.fromRGB(150, 50, 50) else GREY
	levelButton.Text = "Level " .. (level + 1)
	placeButton.Text = if removing then "Take down" else "Place"
	local def = Build.LIST[selected]
	hint.Text = if removing
		then "Pick a piece to take down. You get the materials back."
		else def.name .. ": " .. needText(def)
end

local function choose(index: number)
	selected, removing = index, false
	page = math.ceil(index / PAGE)
	clearBoxes() -- a ramp's ghost is a different kind of part
	refresh()
end

for index, def in Build.LIST do
	local made = button(pieceRow, def.name, GREY)
	made.Activated:Connect(function()
		choose(index)
	end)
	pieceButtons[index] = made
end

moreButton.Activated:Connect(function()
	page = page % math.ceil(#Build.LIST / PAGE) + 1
	for index, def in Build.LIST do
		if math.ceil(index / PAGE) == page and offered(def) then
			choose(index)
			return
		end
	end
end)

local function myPlot(): Model?
	local plot = Workspace:FindFirstChild("Yard_" .. player.UserId)
	return if plot and plot:IsA("Model") then plot else nil
end

local function clearGhosts()
	clearBoxes()
	mark.Enabled = false
	mark.Adornee = nil
	doomed = nil
	target = nil
end

-- The HUD buttons under the bar would be tapped by mistake; the toast and goal text stay.
local function showHud(shown: boolean)
	local hud = playerGui:FindFirstChild("MotorTycoonUI")
	if not hud then
		return
	end
	local map = playerGui:FindFirstChild("MapScreen")
	local mapButton = map and map:FindFirstChild("MapButton")
	if mapButton and mapButton:IsA("GuiObject") then
		mapButton.Visible = shown
	end
	for _, name in
		{ "YardButton", "YardPanel", "CarryHud", "CodexButton", "PaintButton", "PaintPanel" }
	do
		local found = hud:FindFirstChild(name)
		if found and found:IsA("GuiObject") then
			if name == "YardPanel" or name == "PaintPanel" then
				found.Visible = false
			else
				found.Visible = shown
			end
		end
	end
end

local function stop()
	if not building then
		return
	end
	building = false
	player:SetAttribute("BuildingYard", false)
	ContextActionService:UnbindAction("MotorBuild")
	if priorPromptEnabled ~= nil then
		ProximityPromptService.Enabled = priorPromptEnabled
		priorPromptEnabled = nil
	end
	for _, connection in pieceConnections do
		connection:Disconnect()
	end
	table.clear(pieceConnections)
	piecesFolder = nil
	occupiedCells = nil
	table.clear(touchStarts)
	bar.Visible = false
	clearGhosts()
	showHud(true)
end

local updateAim: () -> ()

-- Confirm against the latest aim, including after a tap, rotation or level change.
local function act()
	if not building then
		return
	end
	occupiedCells = nil -- replication may have added a piece before its child signal runs
	updateAim()
	if not building then
		return
	end
	if removing then
		if doomed then
			Remotes.get("BuildAction"):FireServer("remove", doomed:GetAttribute("Code"))
		end
		return
	end
	local at = target
	if at then
		Remotes.get("BuildAction"):FireServer("place", at.id, at.x, at.z, at.y, at.r)
	end
end

local function rotate()
	turn = (turn + 1) % 4
end

local function nextLevel()
	level = (level + 1) % (Build.MAX_LEVEL + 1)
	refresh()
end

local function start()
	if building or not myPlot() or player:GetAttribute("PlacingMachine") == true then
		return
	end
	building = true
	player:SetAttribute("BuildingYard", true)
	touchPoint = nil
	priorPromptEnabled = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	GuiService.SelectedObject = nil
	bar.Visible = true
	showHud(false)
	refresh()
	ContextActionService:BindActionAtPriority(
		"MotorBuild",
		function(_name: string, state: Enum.UserInputState, input: InputObject)
			if state == Enum.UserInputState.Begin then
				if input.KeyCode == Enum.KeyCode.ButtonA then
					act()
				elseif input.KeyCode == Enum.KeyCode.ButtonB then
					stop()
				elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
					rotate()
				elseif input.KeyCode == Enum.KeyCode.ButtonL1 then
					nextLevel()
				elseif input.KeyCode == Enum.KeyCode.ButtonY then
					-- walks along the pieces, then Remove, then back to the first
					if removing then
						choose(1)
					else
						local index = selected + 1
						while Build.LIST[index] and not offered(Build.LIST[index]) do
							index += 1
						end
						if Build.LIST[index] then
							choose(index)
						else
							removing = true
							refresh()
						end
					end
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		3000,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonB,
		Enum.KeyCode.ButtonR1,
		Enum.KeyCode.ButtonL1,
		Enum.KeyCode.ButtonY
	)
end

open.Activated:Connect(start)
doneButton.Activated:Connect(stop)
player.CharacterRemoving:Connect(stop)
turnButton.Activated:Connect(rotate)
levelButton.Activated:Connect(nextLevel)
placeButton.Activated:Connect(act)
removeButton.Activated:Connect(function()
	removing = not removing
	refresh()
end)

local function taken(plot: Model): { [string]: boolean }
	local folder = plot:FindFirstChild("Pieces")
	if folder ~= piecesFolder then
		for _, connection in pieceConnections do
			connection:Disconnect()
		end
		table.clear(pieceConnections)
		piecesFolder = folder
		occupiedCells = nil
		if folder then
			local function refreshPieces()
				occupiedCells = nil
			end
			table.insert(pieceConnections, folder.ChildAdded:Connect(refreshPieces))
			table.insert(pieceConnections, folder.ChildRemoved:Connect(refreshPieces))
		end
	end
	if occupiedCells then
		return occupiedCells
	end
	local out = {}
	if folder then
		for _, model in folder:GetChildren() do
			local piece = Build.decode(model:GetAttribute("Code"))
			if piece then
				for _, key in Build.slots(piece) do
					out[key] = true
				end
			end
		end
	end
	occupiedCells = out
	return out
end

local function valid(plot: Model, piece: Build.Piece): boolean
	local cells = plot:GetAttribute("Cells")
	if not Build.fits(piece, if typeof(cells) == "number" then cells else Yard.CELLS) then
		return false
	end
	local used = taken(plot)
	for _, key in Build.slots(piece) do
		if used[key] then
			return false
		end
	end
	for _, child in plot:GetChildren() do
		local rect = PlacementPreview.machineRect(child)
		if rect and Build.hitsMachine(piece, rect) then
			return false
		end
	end
	return true
end

local function aimRay(camera: Camera): Ray
	local mode = inputMode()
	if mode == "mouse" then
		local mouse = UserInputService:GetMouseLocation()
		return camera:ViewportPointToRay(mouse.X, mouse.Y)
	elseif mode == "touch" and touchPoint then
		return camera:ScreenPointToRay(touchPoint.X, touchPoint.Y)
	end
	local size = camera.ViewportSize
	return camera:ViewportPointToRay(size.X / 2, size.Y / 2)
end

local function aimRemove(plot: Model, ray: Ray)
	local folder = plot:FindFirstChild("Pieces")
	local found: Model? = nil
	if folder then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { folder }
		local hit = Workspace:Raycast(ray.Origin, ray.Direction * 500, params)
		local model = hit and hit.Instance.Parent
		if model and model:IsA("Model") then
			found = model
		end
	end
	doomed = found
	mark.Adornee = found
	mark.Enabled = found ~= nil
end

local function aimPlace(plot: Model, ray: Ray)
	local origin = plot:GetAttribute("Origin")
	target = nil
	if typeof(origin) ~= "Vector3" then
		clearBoxes()
		return
	end
	local def = Build.LIST[selected]
	-- Aim at the plane the piece stands on (its top for a roof), so upper levels land where you point.
	local height = Build.BASE + level * Build.LEVEL_HEIGHT
	if def.kind == "roof" then
		height += Build.LEVEL_HEIGHT
	end
	local hit = PlacementPreview.onPlane(ray, origin.Y + height)
	local cellsAttr = plot:GetAttribute("Cells")
	local cells = if typeof(cellsAttr) == "number" then cellsAttr else Yard.CELLS
	local x = if hit then Yard.snapCell(hit.X - origin.X, 1, cells) else nil
	local z = if hit then Yard.snapCell(hit.Z - origin.Z, 1, cells) else nil
	if x == nil or z == nil then
		clearBoxes()
		return
	end
	local piece: Build.Piece = { id = def.id, x = x, z = z, y = level, r = turn }
	local fits = valid(plot, piece)
	target = if fits then piece else nil
	local color = if fits
		then Color3.fromRGB(80, 220, 120)
		else Color3.fromRGB(230, 70, 70)
	local boxes = Build.boxes(piece)
	while #ghosts > #boxes do
		(table.remove(ghosts) :: Part):Destroy()
	end
	for index, box in boxes do
		local part = ghosts[index]
		if not part then
			part = if box.role == "wedge" then Instance.new("WedgePart") else Instance.new("Part")
			part.Name = "BuildGhost"
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.Transparency = 0.45
			part.Material = Enum.Material.Neon
			part.Parent = Workspace
			ghosts[index] = part
		end
		part.Color = color
		part.Size = Vector3.new(box.size[1], box.size[2], box.size[3])
		local at = origin + Vector3.new(box.at[1], box.at[2], box.at[3])
		part.CFrame = if box.role == "wedge"
			then CFrame.new(at) * CFrame.Angles(0, math.rad(180 - 90 * (box.turn or 0)), 0)
			else CFrame.new(at)
	end
end

updateAim = function()
	if not building then
		return
	end
	local plot = myPlot()
	local camera = Workspace.CurrentCamera
	if not plot or not camera or player:GetAttribute("BuildOn") ~= true then
		stop()
		return
	end
	local mode = inputMode()
	placeButton.Visible = mode ~= "mouse"
	if removing then
		clearBoxes()
		target = nil
		aimRemove(plot, aimRay(camera))
	else
		mark.Enabled = false
		doomed = nil
		aimPlace(plot, aimRay(camera))
	end
end

local function updateEntry()
	entryGui.Enabled = player:GetAttribute("BuildOn") == true and not building
end

player:GetAttributeChangedSignal("BuildOn"):Connect(updateEntry)
player:GetAttributeChangedSignal("BuildingYard"):Connect(updateEntry)
updateEntry()
RunService.RenderStepped:Connect(updateAim)
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	if not building then
		return
	end
	if input.UserInputType == Enum.UserInputType.Touch and not processed then
		touchStarts[input] = input.Position
	elseif processed then
		return
	elseif input.KeyCode == Enum.KeyCode.R then
		rotate()
	elseif input.KeyCode == Enum.KeyCode.V then
		nextLevel()
	elseif input.KeyCode == Enum.KeyCode.X then
		removing = not removing
		refresh()
	elseif input.KeyCode == Enum.KeyCode.B then
		stop()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		act()
	end
end)
-- A tap moves the aim; a drag is the camera and moves nothing. Only the Place button confirms.
UserInputService.InputEnded:Connect(function(input: InputObject)
	local start_ = touchStarts[input]
	touchStarts[input] = nil
	if start_ and building and (input.Position - start_).Magnitude < 12 then
		touchPoint = Vector2.new(input.Position.X, input.Position.Y)
	end
end)
