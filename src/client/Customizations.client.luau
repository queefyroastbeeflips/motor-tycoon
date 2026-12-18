-- C182: Garage customization panel UI - paint colors and name plates selection
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

-- Customization data from server (C182 garage service)
local Shared = require(script.Parent.Server.GarageCustomizationService)
local Config = script.Parent.Parent:WaitForChild("Config")
local Parts = require(Config:WaitForChild("Parts"))

-- C182: paint/name plate slots reference (from server Parts.luau changes)
local PAINTS = Shared.COLORS as { { id: string, name: string, hex: table, displayHex: string } }
local PLATES = Shared.PLATES as { { id: string, name: string, type: string } }

-- Remote for sync with server customization state
local CustomizeRemote = script.Parent:GetFirstChild("CustomizeRemote") or Instance.new("RemoteEvent")
CustomizeRemote.Name = "CustomizeRemote"
CustomizeRemote.Parent = script.Parent

-- Setup remote event handlers
CustomizeRemote.OnClientEvent:Connect(function(player, type, payload)
\tif player ~= Players.LocalPlayer then return end\n\tif not frame then return end\n\n\tlocal function playSound()\\n\\tlocal Sfx = require(script.Parent.Parent.Server.SFX)\n\\tlocal soundPath = { "Garage/plate", "Garage/paint" }[type]
\\tif soundPath and SoundService then\\n\\t\\tlocal sfx = SoundService:GetSound(soundPath) or Instance.new("BuckedSound")
\\t\\tsfx.Volume = 0.3
\\t\\tsfx.SoundID = Sfx.GetRandomSound(soundPath, Enum.SoundType.Humanoid)
\\t\\tsfx.PlayInPlace(player.Character:WaitForChild("HumanoidRootPart"), 1)
\\tend\nend

local function applyCustomization(type, id, player)\\n\tlocal data = DataService.get(player)
\\tif not data then return end
\\tif type == "paint" and id then\\n\\t\\tpart = Parts.findPaint(player, id)
\\tif part and PartService then\\n\\t\\t\\tpartService:ApplyColor(part, CustomizeService.COLORS[id])
\\tend\\n\tend\nend

CustomizeRemote.OnServerEvent:Connect(function(player, newPaintId, newPlateId)
\tif not DataService.get(player) then return end
\tDataService.update(player, { paint = newPaintId, plate = newPlateId })
\tNotifyService.send(player, "Garage: customizations applied")
end)

-- Local selections (sync with server)
local currentPaint: string? = nil
local currentPlate: string? = nil

function renderCustomization()
\tif not frame then return end
    
\t-- Paint section header
\tlocal paintTitle = Instance.new("TextLabel")
\tpaintTitle.Size = UDim2.fromOffset(0, 35)
\tpaintTitle.Position = UDim2.fromOffset(0, -14)
\tpaintTitle.BackgroundTransparency = 1
\tpaintTitle.TextColor3 = Color3.fromRGB(170, 200, 255)
\tpaintTitle.Font = Enum.Font.GothamBold
\tpaintTitle.TextScaled = true
\tpaintTitle.Text = "Paint"
\tpaintTitle.Parent = frame
	
\t-- Paint color buttons using P.INK palette
\tlocal paintBtns = Instance.new("ScrollingFrame")
\tpaintBtns.Size = UDim2.new(1, -30, 1, -50)
\tpaintBtns.Position = UDim2.fromOffset(0, 16)
\tpaintBtns.BackgroundTransparency = 1
\tpaintBtns.BorderSizePixel = 0
\tpaintBtns.ScrollBarThickness = 6
\tpaintBtns.Selectable = false
\tpaintBtns.CanvasSize = UDim2.new()
\tpaintBtns.AutoCanvasSize = Enum.AutomaticSize.Y
\tpaintBtns.Parent = frame
	
\tlocal paintLayout = Instance.new("UIListLayout")
\tpaintLayout.Padding = UDim.new(0, 5)
\tpaintLayout.SortOrder = Enum.SortOrder.Name
\tpaintLayout.Parent = paintBtns
	
\tfor _, p in ipairs(PAINTS) do
\t\tlocal btn = Instance.new("TextButton")
\t\tbtn.Size = UDim2.fromOffset(30, 35)
\t\tbtn.Position = UDim2.fromOffset(paletteX / #PAINTS + 5, paletteY - (paletteRows * 14) - 7)
\t\tbtn.BackgroundTransparency = 1
\t\tbtn.BackgroundColor3 = Color3.fromRGB(tonumber(p.hex[1]), tonumber(p.hex[2]), tonumber(p.hex[3]))
\t\tbtn.TextColor3 = P.INK[1]
\t\tbtn.TextScaled = true
\t\tbtn.Font = Enum.Font.GothamBold
\t\tbtn.Text = p.name
\t\tbtn.Parent = paintBtns
\t\tlocal isUiKit = true
\t\tif isUiKit then
\t\t\tbtn.BackgroundTransparency = 1
\t\t\tbtn.MouseButton1Click:Connect(function()
\t\t\t\text("paintClicked", { paintId = p.id })
\t\t\tend)
\t\telse
\t\t\tbtn.MouseButton1Click:Connect(function()
\t\t\t\text("customizationChanged", { newPaint = p.id })
\t\t\tend)
\t\tend
\tend
	
\t-- Name plate section header below paints
\tlocal plateTitle = Instance.new("TextLabel")
\tplateTitle.Size = UDim2.fromOffset(0, 35)
\tplateTitle.Position = UDim2.fromOffset(0, 48)
\tplateTitle.BackgroundTransparency = 1
\tplateTitle.TextColor3 = Color3.fromRGB(170, 200, 255)
\tplateTitle.Font = Enum.Font.GothamBold
\tplateTitle.TextScaled = true
\tplateTitle.Text = "Name Plate"
\tplateTitle.Parent = frame
	
\t-- Name plate style buttons
\tlocal plateBtns = Instance.new("ScrollingFrame")
\tplateBtns.Size = UDim2.new(1, -30, 1, -50)
\tplateBtns.Position = UDim2.fromOffset(0, 84)
\tplateBtns.BackgroundTransparency = 1
\tplateBtns.BorderSizePixel = 0
\tplateBtns.ScrollBarThickness = 6
\tplateBtns.Selectable = false
\tplateBtns.CanvasSize = UDim2.new()
\tplateBtns.AutoCanvasSize = Enum.AutomaticSize.Y
\tplateBtns.Parent = frame
	
\tlocal plateLayout = Instance.new("UIListLayout")
\tplateLayout.Padding = UDim.new(0, 5)
\tplateLayout.SortOrder = Enum.SortOrder.Name
\tplateLayout.Parent = plateBtns
	
\tfor _, pl in ipairs(PLATES) do
\t\tlocal btn = Instance.new("TextButton")
\t\tbtn.Size = UDim2.fromOffset(30, 35)
\t\tbtn.Position = UDim2.fromOffset(10, 4)
\t\tbtn.BackgroundTransparency = 1
\t\tbtn.BackgroundColor3 = P.DARK_GREY
\t\tbtn.TextColor3 = P.INK[1]
\t\tbtn.TextScaled = true
\t\tbtn.Font = Enum.Font.GothamBold
\t\tbtn.Text = pl.name
\t\tbtn.Parent = plateBtns
\t\tlocal isUiKit = true
\t\tif isUiKit then
\t\t\tbtn.BackgroundTransparency = 1
\t\t\tbtn.MouseButton1Click:Connect(function()
\t\t\t\text("plateClicked", { plateId = pl.id })
\t\t\tend)
\t\telse
\t\t\tbtn.MouseButton1Click:Connect(function()
\t\t\t\text("customizationChanged", { newPlate = pl.id })
\t\t\tend)
\t\tend
\tend
\tpaintBtns:SetChildren(paintBtns:GetChildren())
\tpaintBtns.CanvasSize = UDim2.fromOffset(0, 170)
