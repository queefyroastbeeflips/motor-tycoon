--!strict
-- Applies the 44 px touch-target rule (UiKit) to panels built in init.client.luau without editing that file.
-- Only named panels, so the yard grid and other layouts that depend on exact cell sizes are left alone.
local Players = game:GetService("Players")

local UiKit = require(script.Parent:WaitForChild("UiKit"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local main = playerGui:WaitForChild("MotorTycoonUI")

task.spawn(function()
	local mapGui = playerGui:WaitForChild("MapScreen", 30)
	if mapGui then
		UiKit.enforce(mapGui) -- the Map (M) button
	end
end)

local PANELS = { "PaintPanel" }
for _, name in PANELS do
	task.spawn(function()
		local panel = main:WaitForChild(name, 30)
		if panel then
			UiKit.enforce(panel)
			if name == "PaintPanel" and panel:IsA("GuiObject") then
				-- Swatches sit on a 44 px pitch (3 per row) and the list grows with every new colour:
				-- make the panel tall enough for all of them (it is anchored at its bottom edge).
				task.wait(1)
				local count = 0
				for _, child in panel:GetChildren() do
					if child:IsA("GuiButton") and string.sub(child.Name, 1, 6) == "Swatch" then
						count += 1
					end
				end
				-- init.client.luau lays swatches out five to a row on a 50 px pitch starting at y 36.
				local rows = math.ceil(count / 5)
				panel.Size =
					UDim2.new(panel.Size.X.Scale, panel.Size.X.Offset, 0, 36 + rows * 50 + 4)
			end
		end
	end)
end
