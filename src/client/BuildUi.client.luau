--!strict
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
local Machines = require(Config:WaitForChild("Machines"))
local Materials = require(Config:WaitForChild("Materials"))
local Yard = require(Config:WaitForChild("Yard"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))
local F = UiKit.FONTS

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "BuildUi"
gui.ResetOnSpawn = false
gui.DisplayOrder = 2
gui.Parent = playerGui
UiKit.enforce(gui)

local buttonLimits: { UITextSizeConstraint } = {}

local function button(parent: Instance, value: string, color: Color3): TextButton
	local pal = UiKit.PALETTE
	local made = Instance.new("TextButton")
	made.BackgroundColor3 = color
	made.TextColor3 = pal.TEXT
	made.TextScaled = true
	made.TextWrapped = true
	made.TextTruncate = Enum.TextTruncate.AtEnd
	made.Font = F.BOLD
	made.Text = value
	made.Parent = parent
	Instance.new("UICorner").Parent = made
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = UiKit.fontSize(20)
	limit.MinTextSize = UiKit.MIN_BODY_TEXT
	limit.Parent = made
	table.insert(buttonLimits, limit)
	return made
end

local open = button(gui, "Build", UiKit.PALETTE.AMBER)
open.AnchorPoint = Vector2.new(0, 1)
open.Visible = false

local bar = Instance.new("Frame")
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.Position = UDim2.new(0.5, 0, 1, -8)
bar.Size = UDim2.new(0.96, 0, 0, 130)
bar.BackgroundColor3 = UiKit.PALETTE.INK
bar.BackgroundTransparency = 0.2
bar.Visible = false
bar.Parent = gui
Instance.new("UICorner").Parent = bar
local barLimit = Instance.new("UISizeConstraint")
barLimit.Parent = bar

-- Same rule as the other HUD buttons: on a short or portrait touch screen they sit under the goal banner
-- (Build after Menu; the left end of that row is the Stats button) and the bottom corners belong to the
-- thumbstick and jump button, so the bar stays clear of thumb zones.
local function layout()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local size = camera.ViewportSize
	local compact = UserInputService.TouchEnabled and (size.Y < 500 or size.X < 500)
	local narrow = size.X < 1530
	open.AnchorPoint = Vector2.new(0, if compact then 0 else 1)
	open.Position = if compact
		then UDim2.fromOffset(160, 56)
		elseif narrow then UDim2.new(0, 10, 1, -102)
		else UDim2.new(0, 10, 1, -64) -- above Yard: the bottom row is full
	open.Size = if compact then UDim2.fromOffset(92, 44) else UDim2.fromOffset(110, 44)
	bar.Position = UDim2.new(0.5, 0, 1, if compact then -12 else -8)
	barLimit.MaxSize = Vector2.new(
		math.min(if compact then 460 else 560, math.max(280, math.floor(size.X - 16))),
		math.max(130, bar.Size.Y.Offset)
	)
end
local camConn: RBXScriptConnection? = nil
local function bindCamera(camera: Camera?)
	if camConn then
		camConn:Disconnect()
		camConn = nil
	end
	if camera then
		camConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end
end
bindCamera(Workspace.CurrentCamera)
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	bindCamera(Workspace.CurrentCamera)
	layout()
end)
layout()

local hint = Instance.new("TextLabel")
hint.Size = UDim2.new(1, -12, 0, 22)
hint.Position = UDim2.fromOffset(6, 3)
hint.BackgroundTransparency = 1
hint.TextColor3 = UiKit.PALETTE.TEXT
hint.TextScaled = true
hint.TextWrapped = true
hint.TextTruncate = Enum.TextTruncate.AtEnd
hint.Font = Enum.Font.Gotham
hint.Parent = bar
local hintLimit = Instance.new("UITextSizeConstraint")
hintLimit.MaxTextSize = UiKit.fontSize(16)
hintLimit.MinTextSize = UiKit.MIN_BODY_TEXT
hintLimit.Parent = hint

local function row(y: number): Frame
	local made = Instance.new("Frame")
	made.Size = UDim2.new(1, -8, 0, 48)
	made.Position = UDim2.fromOffset(4, y)
	made.BackgroundTransparency = 1
	made.Parent = bar
	return made
end
local pieceRow, actionRow = row(27), row(79)

local function applyTextScale()
	local hintH = math.max(22, UiKit.fontSize(16) * (if UiKit.textScale() > 1.1 then 2 else 1) + 6)
	local rowH = math.max(48, math.floor(48 * math.min(UiKit.textScale(), 1.2) + 0.5))
	local barH = hintH + rowH * 2 + 12
	for _, limit in buttonLimits do
		limit.MaxTextSize = UiKit.fontSize(20)
	end
	hintLimit.MaxTextSize = UiKit.fontSize(16)
	hint.Size = UDim2.new(1, -12, 0, hintH)
	pieceRow.Size = UDim2.new(1, -8, 0, rowH)
	pieceRow.Position = UDim2.fromOffset(4, 5 + hintH)
	actionRow.Size = UDim2.new(1, -8, 0, rowH)
	actionRow.Position = UDim2.fromOffset(4, 5 + hintH + rowH + 4)
	bar.Size = UDim2.new(0.96, 0, 0, barH)
	local prevMax = barLimit.MaxSize
	barLimit.MaxSize = Vector2.new(prevMax.X, barH)
end
applyTextScale()
GuiService:GetPropertyChangedSignal("PreferredTextSize"):Connect(applyTextScale)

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
local target: { x: number, z: number }? = nil
local doomed: Model? = nil
local ghosts: { BasePart } = {}
local PAGE = 5
local page = 1

local mark = Instance.new("Highlight")
mark.FillColor = UiKit.PALETTE.RED
mark.Enabled = false
mark.Parent = gui

local pieceButtons: { TextButton } = {}
local moreButton = button(pieceRow, "More", UiKit.PALETTE.BLUE)
local removeButton = button(pieceRow, "Remove", UiKit.PALETTE.ROW)

local turnButton = button(actionRow, "Turn", UiKit.PALETTE.BLUE)
local levelButton = button(actionRow, "Level 1", UiKit.PALETTE.BLUE)
local placeButton = button(actionRow, "Place", UiKit.PALETTE.GREEN)
local doneButton = button(actionRow, "Done", UiKit.PALETTE.RED)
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

local function wireBarFocus(shown: { number })
	local topRow: { GuiObject } = {}
	for _, index in shown do
		table.insert(topRow, pieceButtons[index])
	end
	table.insert(topRow, moreButton)
	table.insert(topRow, removeButton)
	UiKit.wireFocusOrder(topRow, #topRow, false)
	local bottomRow: { GuiObject } = { turnButton, levelButton, placeButton, doneButton }
	UiKit.wireFocusOrder(bottomRow, #bottomRow, false)
	for i, topBtn in topRow do
		local bIdx = math.clamp(math.ceil(i * #bottomRow / math.max(1, #topRow)), 1, #bottomRow)
		topBtn.NextSelectionDown = bottomRow[bIdx]
	end
	for i, botBtn in bottomRow do
		local tIdx = math.clamp(math.ceil(i * #topRow / #bottomRow), 1, math.max(1, #topRow))
		if topRow[tIdx] then
			botBtn.NextSelectionUp = topRow[tIdx]
		end
	end
end

local function refresh()
	local pal = UiKit.PALETTE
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
		made.BackgroundColor3 = if not removing and index == selected then pal.GREEN else pal.ROW
		made.TextColor3 = pal.TEXT
	end
	removeButton.BackgroundColor3 = if removing then pal.RED else pal.ROW
	removeButton.TextColor3 = pal.TEXT
	levelButton.Text = "Level " .. (level + 1)
	placeButton.Text = if removing then "Take down" else "Place"
	local def = Build.LIST[selected]
	hint.Text = if removing
		then "Pick a piece to take down. You get the materials back."
		else def.name .. ": " .. needText(def)
	wireBarFocus(shown)
end

local function applyPalette()
	local pal = UiKit.PALETTE
	open.BackgroundColor3 = pal.AMBER
	open.TextColor3 = pal.TEXT
	bar.BackgroundColor3 = pal.INK
	hint.TextColor3 = pal.TEXT
	mark.FillColor = pal.RED
	moreButton.BackgroundColor3 = pal.BLUE
	moreButton.TextColor3 = pal.TEXT
	turnButton.BackgroundColor3 = pal.BLUE
	turnButton.TextColor3 = pal.TEXT
	levelButton.BackgroundColor3 = pal.BLUE
	levelButton.TextColor3 = pal.TEXT
	placeButton.BackgroundColor3 = pal.GREEN
	placeButton.TextColor3 = pal.TEXT
	doneButton.BackgroundColor3 = pal.RED
	doneButton.TextColor3 = pal.TEXT
	refresh()
end

UiKit.onPaletteChanged(applyPalette)

local function choose(index: number)
	selected, removing = index, false
	page = math.ceil(index / PAGE)
	clearBoxes() -- a ramp's ghost is a different kind of part
	refresh()
end

for index, def in Build.LIST do
	local made = button(pieceRow, def.name, UiKit.PALETTE.ROW)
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

local priorFocus: GuiObject? = nil

local function isGamepadOrKeyboard(): boolean
	local last = UserInputService:GetLastInputType()
	return UserInputService.GamepadEnabled
		or string.sub(last.Name, 1, 7) == "Gamepad"
		or last == Enum.UserInputType.Keyboard
end

UiKit.focusOnOpen(bar, function(): GuiObject?
	return doneButton
end)

local function stop()
	if not building then
		return
	end
	building = false
	ContextActionService:UnbindAction("MotorBuild")
	ProximityPromptService.Enabled = true
	bar.Visible = false
	clearGhosts()
	showHud(true)
	if isGamepadOrKeyboard() then
		task.defer(function()
			if priorFocus and priorFocus:IsDescendantOf(playerGui) and priorFocus.Visible then
				GuiService.SelectedObject = priorFocus
			elseif open.Visible then
				GuiService.SelectedObject = open
			end
		end)
	end
end

-- The saved number of the aimed piece, or the request to place one.
local function act()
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
		local id = Build.LIST[selected].id
		Remotes.get("BuildAction"):FireServer("place", id, at.x, at.z, level, turn)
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
	touchPoint = nil
	priorFocus = GuiService.SelectedObject
	ProximityPromptService.Enabled = false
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
turnButton.Activated:Connect(rotate)
levelButton.Activated:Connect(nextLevel)
placeButton.Activated:Connect(act)
removeButton.Activated:Connect(function()
	removing = not removing
	refresh()
end)

local function taken(plot: Model): { [string]: boolean }
	local out: { [string]: boolean } = {}
	local folder = plot:FindFirstChild("Pieces")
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
	for _, inst in plot:GetDescendants() do
		local machineId = inst:GetAttribute("MachineId")
		if typeof(machineId) == "string" then
			local cx = inst:GetAttribute("Cx")
			local cz = inst:GetAttribute("Cz")
			local w = inst:GetAttribute("W")
			local d = inst:GetAttribute("D")
			if
				typeof(cx) == "number"
				and typeof(cz) == "number"
				and typeof(w) == "number"
				and typeof(d) == "number"
			then
				local machineDef = Machines[machineId]
				local rect: Build.Rect = {
					cx = cx,
					cz = cz,
					w = w,
					d = d,
					flat = machineDef ~= nil and machineDef.flat == true,
				}
				if Build.hitsMachine(piece, rect) then
					return false
				end
			end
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
	local originAttr = plot:GetAttribute("Origin")
	if typeof(originAttr) ~= "Vector3" then
		return
	end
	local origin = originAttr
	local def = Build.LIST[selected]
	-- Aim at the plane the piece stands on (its top for a roof), so upper levels land where you point.
	local height = Build.BASE + level * Build.LEVEL_HEIGHT
	if def.kind == "roof" then
		height += Build.LEVEL_HEIGHT
	end
	if math.abs(ray.Direction.Y) < 1e-4 then
		return
	end
	local t = (origin.Y + height - ray.Origin.Y) / ray.Direction.Y
	if t < 0 then
		return
	end
	local hit = ray.Origin + ray.Direction * t
	local cellsAttr = plot:GetAttribute("Cells")
	local cells = if typeof(cellsAttr) == "number" then cellsAttr else Yard.CELLS
	local x = math.clamp(math.floor((hit.X - origin.X) / Yard.CELL), 0, cells - 1)
	local z = math.clamp(math.floor((hit.Z - origin.Z) / Yard.CELL), 0, cells - 1)
	target = { x = x, z = z }
	local piece: Build.Piece = { id = def.id, x = x, z = z, y = level, r = turn }
	local pal = UiKit.PALETTE
	local color = if valid(plot, piece) then pal.SUCCESS_TEXT else pal.ERROR
	local boxes = Build.boxes(piece)
	while #ghosts > #boxes do
		local removed = table.remove(ghosts)
		if removed then
			removed:Destroy()
		end
	end
	for index, box in boxes do
		local part = ghosts[index]
		if not part then
			local created: BasePart = if box.role == "wedge"
				then Instance.new("WedgePart")
				else Instance.new("Part")
			created.Name = "BuildGhost"
			created.Anchored = true
			created.CanCollide = false
			created.CanQuery = false
			created.Transparency = 0.45
			created.Material = Enum.Material.Neon
			created.Parent = Workspace
			ghosts[index] = created
			part = created
		end
		part.Color = color
		part.Size = Vector3.new(box.size[1], box.size[2], box.size[3])
		local at = origin + Vector3.new(box.at[1], box.at[2], box.at[3])
		part.CFrame = if box.role == "wedge"
			then CFrame.new(at) * CFrame.Angles(0, math.rad(180 - 90 * (box.turn or 0)), 0)
			else CFrame.new(at)
	end
end

RunService.RenderStepped:Connect(function()
	local hud = playerGui:FindFirstChild("MotorTycoonUI")
	local panel = hud and hud:FindFirstChild("YardPanel")
	local covered = panel ~= nil and panel:IsA("GuiObject") and panel.Visible -- the list opens over this spot
	open.Visible = not building and not covered and player:GetAttribute("BuildOn") == true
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
end)

local touchStarts: { [InputObject]: Vector3 } = {}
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
