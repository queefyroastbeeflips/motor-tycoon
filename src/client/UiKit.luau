--!strict
-- UiKit: small mobile, controller and accessibility helpers for the build lane's panels (M1).
--   UiKit.fit(frame, maxW, maxH)   panel that never exceeds 92 percent of the screen, centred under the goal banner
--   UiKit.enforce(gui)             every GuiButton under gui gets at least 44 x 44 px (new ones too)
--   UiKit.focusOnOpen(frame, pick) when the frame becomes visible on a gamepad, select pick() (clears on close)
--   UiKit.closeOnB(frame)          while the frame is open on a gamepad, B closes it
--   UiKit.textScale()              GuiService.PreferredTextSize as a multiplier (1 normal)
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local UiKit = {}

local MIN_TOUCH = 44

function UiKit.inputMode(): "touch" | "gamepad" | "keyboard"
	local last = UserInputService:GetLastInputType()
	if string.sub(last.Name, 1, 7) == "Gamepad" then
		return "gamepad"
	elseif last == Enum.UserInputType.Touch then
		return "touch"
	elseif not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled then
		if UserInputService.GamepadEnabled then
			return "gamepad"
		elseif UserInputService.TouchEnabled then
			return "touch"
		end
	end
	return "keyboard"
end

function UiKit.reducedMotion(): boolean
	if Players.LocalPlayer:GetAttribute("Setting_reducedMotion") == true then
		return true
	end
	local ok, preferred = pcall(function()
		return GuiService.ReducedMotionEnabled
	end)
	return ok and preferred == true
end

-- "$1,250": money with thousands commas, so big prices read at a glance.
function UiKit.money(amount: number): string
	local text = tostring(math.floor(math.abs(amount) + 0.5))
	local count = 1
	while count > 0 do
		text, count = string.gsub(text, "^(%d+)(%d%d%d)", "%1,%2")
	end
	return (if amount < 0 then "-$" else "$") .. text
end

function UiKit.fit(frame: GuiObject, maxW: number, maxH: number)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.5, 40) -- below the goal banner
	frame.Size = UDim2.new(0.92, 0, 0.8, -24) -- the -24 keeps the bottom edge on short phone screens
	local limit = frame:FindFirstChildOfClass("UISizeConstraint")
		or Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(maxW, maxH)
	limit.MinSize = Vector2.new(260, 220)
	limit.Parent = frame
end

local function grow(button: GuiButton)
	if button.Size.X.Scale == 0 and button.Size.X.Offset < MIN_TOUCH then
		button.Size = UDim2.new(0, MIN_TOUCH, button.Size.Y.Scale, button.Size.Y.Offset)
	end
	if button.Size.Y.Scale == 0 and button.Size.Y.Offset < MIN_TOUCH then
		button.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, MIN_TOUCH)
	end
end

local function growGrid(layout: UIGridLayout)
	if layout.CellSize.Y.Scale == 0 and layout.CellSize.Y.Offset < MIN_TOUCH then
		layout.CellSize = UDim2.new(layout.CellSize.X.Scale, layout.CellSize.X.Offset, 0, MIN_TOUCH)
	end
end

local function fix(d: Instance)
	if d:IsA("GuiButton") then
		grow(d)
	elseif d:IsA("UIGridLayout") then
		growGrid(d)
	end
end

function UiKit.enforce(gui: Instance)
	for _, d in gui:GetDescendants() do
		fix(d)
	end
	gui.DescendantAdded:Connect(fix)
end

function UiKit.addCloseButton(frame: GuiObject): TextButton
	local button = Instance.new("TextButton")
	button.Name = "Close"
	button.Size = UDim2.fromOffset(44, 44)
	button.Position = UDim2.new(1, -50, 0, 4)
	button.BackgroundColor3 = Color3.fromRGB(115, 48, 48)
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 20
	button.Text = "X"
	button.Parent = frame
	Instance.new("UICorner").Parent = button
	button.Activated:Connect(function()
		frame.Visible = false
	end)
	return button
end

function UiKit.focusOnOpen(frame: GuiObject, pick: () -> GuiObject?)
	local function focus(onlyIfEmpty: boolean)
		if not frame.Parent or not frame.Visible or UiKit.inputMode() ~= "gamepad" then
			return
		end
		if onlyIfEmpty and GuiService.SelectedObject then
			return
		end
		local target = pick()
		if target and target:IsDescendantOf(frame) and target.Visible then
			GuiService.SelectedObject = target
		end
	end
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if frame.Visible then
			task.defer(focus, false)
		elseif GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame) then
			GuiService.SelectedObject = nil
		end
	end)
	local inputChanged = UserInputService.LastInputTypeChanged:Connect(function()
		focus(true)
	end)
	frame.Destroying:Once(function()
		inputChanged:Disconnect()
	end)
end

local closers = 0

function UiKit.closeOnB(frame: GuiObject)
	closers += 1
	local name = "UiKitClose" .. closers
	frame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not frame.Visible then
			ContextActionService:UnbindAction(name)
		else
			ContextActionService:BindActionAtPriority(name, function(_, state: Enum.UserInputState)
				if state == Enum.UserInputState.Begin then
					frame.Visible = false
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.ButtonB)
		end
	end)
	frame.Destroying:Once(function()
		ContextActionService:UnbindAction(name)
	end)
end

function UiKit.textScale(): number
	local ok, size = pcall(function()
		return GuiService.PreferredTextSize
	end)
	if not ok then
		return 1
	end
	local name = tostring(size)
	if name:find("Larger") or name:find("Largest") then
		return 1.4
	elseif name:find("Large") then
		return 1.2
	end
	return 1
end

return UiKit
