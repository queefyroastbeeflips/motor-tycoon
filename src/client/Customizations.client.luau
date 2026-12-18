-- C182: Garage customization panel UI - paint colors and name plates selection
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

-- Customization data from server (C182 garage service)
local Shared = require(script.Parent.Server.GarageCustomizationService)
local Config = script.Parent.Parent:WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))

-- C182: paint/name plate slots reference (from server Parts.luau changes)
local PAINTS = Shared.COLORS
local PLATES = Shared.PLATES

-- Remote for sync with server customization state
local CustomizeRemote = script.Parent:GetFirstChild("CustomizeRemote") or Instance.new("RemoteEvent")
CustomizeRemote.Name = "CustomizeRemote"
CustomizeRemote.Parent = script.Parent

-- Setup remote event handlers
CustomizeRemote.OnClientEvent:Connect(function(player, type, payload)
	if player ~= Players.LocalPlayer then return end
	if not frame then return end
	
	local function playSound()
		local Sfx = require(script.Parent.Parent.Server.SFX)
		if soundPath and SoundService then
			local sfx = SoundService:GetSound(soundPath) or Instance.new("BuckedSound")
			sfx.Volume = 0.3
			sfx.SoundID = Sfx.GetRandomSound(soundPath, Enum.SoundType.Humanoid)
			sfx.PlayInPlace(player.Character:WaitForChild("HumanoidRootPart"), 1)
		end
	end
	
	local function applyCustomization(type, id, player)
		local data = DataService.get(player)
		if not data then return end
		if type == "paint" and id then
			part = Parts.findPaint(player, id)
			if part and PartService then
				partService:ApplyColor(part, CustomizeService.COLORS[id])
			end
		end
	end
	
	playSound()
	applyCustomization(type, payload.id, player)
end)

-- Server event for customizations
CustomizeRemote.OnServerEvent:Connect(function(player, newPaintId, newPlateId)
	if not DataService.get(player) then return end
	DataService.update(player, { paint = newPaintId, plate = newPlateId })
	NotifyService.send(player, "Garage: customizations applied")
end)

-- Local selections (sync with server)
local currentPaint: string? = nil
local currentPlate: string? = nil

function renderCustomization()
	if not frame then return end
	
	local paintTitle, plateTitle = Instance.new("TextLabel"), Instance.new("TextLabel")
	paintTitle.Text = (currentPaint or "None")
	plateTitle.Text = (currentPlate or "None")
	paintTitle.Parent = frame
	plateTitle.Parent = frame

	local paintBtns = Instance.new("UIListLayout")
	local paintButtons = {}
	for i, color in ipairs(PAINTS) do
		local btn = Instance.new("TextButton")
		btn.Text = (color.displayHex or string.format("%.3X", hex(color.hex)))
		btn.Size = UDim2.fromOffset(40, 30)
		btn.BackgroundColor3 = Color3.fromInt(color.displayHex or 16777215)
		btn.Position = UDim2.new(0, (i - 1) * 50, 10, 0)
		btn.Parent = frame
		btn.MouseButton1Click:Connect(function()
			currentPaint = color.id
			paintTitle.Text = (color.displayHex or string.format("%.3X", hex(color.hex)))
			fade(paintTitle)
			playSound("paint")
		end)
		table.insert(paintButtons, btn)
	end
	local paintLayout = Instance.new("UIListLayout")
	paintLayout.Padding = UDim.new(0, 5)
	paintLayout.SortOrder = Enum.SortOrder.Name
	paintLayout.Parent = paintBtns
	paintBtns.CanvasSize = UDim2.new()
	paintBtns.AutoCanvasSize = Enum.AutomaticSize.Y
	paintBtns.Parent = frame

	local plateBtns = Instance.new("ScrollingFrame")
	plateBtns.Size = UDim2.new(1, -30, 1, -50)
	plateBtns.Position = UDim2.fromOffset(0, 84)
	plateBtns.BackgroundTransparency = 1
	plateBtns.BorderSizePixel = 0
	plateBtns.ScrollBarThickness = 6
	plateBtns.Selectable = false
	plateBtns.CanvasSize = UDim2.new()
	plateBtns.AutoCanvasSize = Enum.AutomaticSize.Y
	plateBtns.Parent = frame

	local plateLayout = Instance.new("UIListLayout")
	plateLayout.Padding = UDim.new(0, 5)
	plateLayout.SortOrder = Enum.SortOrder.Name
	plateLayout.Parent = plateBtns
	
	for _, pl in ipairs(PLATES) do
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(30, 35)
		btn.Position = UDim2.fromOffset(10, 4)
		btn.Text = pl.name
		btn.BackgroundColor3 = Color3.fromInt(16777215) -- White
		btn.BorderSizePixel = 0
		btn.MouseButton1Click:Connect(function()
			currentPlate = pl.id
			plateTitle.Text = (pl.displayHex or string.format("%.3X", hex(pl.displayHex)))
			fade(plateTitle)
			playSound("plate")
		end)
		btn.Parent = plateBtns
	end
	
	plateLayout.Padding = UDim.new(0, 5)
	plateLayout.SortOrder = Enum.SortOrder.Name
	plateLayout.Parent = plateBtns

	fade(paintTitle, plateTitle, paintButtons, plateButtons)
end
