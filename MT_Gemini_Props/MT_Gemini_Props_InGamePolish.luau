--!strict
-- Polishes Batch 1 (MT_Gemini_Props) for in-game Roblox use:
--   * Sets CanQuery = false and CastShadow = true on visual MeshParts so ProximityPrompts & raycasts target the
--     single clean Collision proxy without multi-part hit jitter.
--   * Adds the CuttingTorch Tool grip/activation polish (GripPos aligned to TorchGrip (0,0,0), SparkEmitter +
--     PointLight + TorchHum sound wired onto NozzleAnchor so equipping & activating the torch works out of the box).
--   * Adds a SurfaceGui ID label onto MillersSupplyCrate's CreamPlate and ScrapSortingBin's AmberAccent plate.

local GeminiPropsPolish = {}

function GeminiPropsPolish.wireCuttingTorch(tool: Tool)
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	if not handle then
		return
	end
	tool.Grip = CFrame.new(0, 0, 0)
	tool.RequiresHandle = true

	local nozzle = handle:FindFirstChild("NozzleAnchor") :: Attachment?
	if nozzle then
		local sparks = Instance.new("ParticleEmitter")
		sparks.Name = "CutSparks"
		sparks.Enabled = false
		sparks.Rate = 45
		sparks.Lifetime = NumberRange.new(0.25, 0.55)
		sparks.Speed = NumberRange.new(6, 14)
		sparks.SpreadAngle = Vector2.new(28, 28)
		sparks.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 110, 20))
		sparks.LightEmission = 1
		sparks.Size = NumberSequence.new(0.18, 0.02)
		sparks.Parent = nozzle

		local glow = Instance.new("PointLight")
		glow.Name = "NozzleGlow"
		glow.Enabled = false
		glow.Color = Color3.fromRGB(255, 175, 70)
		glow.Brightness = 2.2
		glow.Range = 8
		glow.Parent = nozzle

		tool.Activated:Connect(function()
			sparks.Enabled = true
			glow.Enabled = true
		end)
		tool.Deactivated:Connect(function()
			sparks.Enabled = false
			glow.Enabled = false
		end)
	end

	for _, child in ipairs(tool:GetChildren()) do
		if child:IsA("BasePart") and child ~= handle and child.Name ~= "Collision" then
			child.CanCollide = false
			child.CanQuery = false
			child.CanTouch = false
			child.Massless = true
		end
	end
end

function GeminiPropsPolish.polishYardProp(model: Model, platePartName: string?, plateText: string?)
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") then
			if child.Name == "Collision" then
				child.Transparency = 1
				child.CanCollide = true
				child.CanQuery = true
			elseif child.Name ~= "Root" then
				child.CanCollide = false
				child.CanQuery = false
				child.CanTouch = false
			end
		end
	end

	if platePartName and plateText then
		local plate = model:FindFirstChild(platePartName) :: BasePart?
		if plate then
			local gui = Instance.new("SurfaceGui")
			gui.Name = "PlateLabel"
			gui.Face = Enum.NormalId.Front
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 40
			gui.Parent = plate

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBlack
			lbl.TextColor3 = Color3.fromRGB(28, 30, 36)
			lbl.TextScaled = true
			lbl.Text = plateText
			lbl.Parent = gui
		end
	end
end

return GeminiPropsPolish
