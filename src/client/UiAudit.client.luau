--!strict
-- Studio-only UI audit. Set the player attribute RunUiAudit (any new value) from the client command bar and the output
-- lists every visible GuiButton smaller than 44 px, and every button count per ScreenGui. Does nothing in a live game.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

if not RunService:IsStudio() then
	return
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

player:GetAttributeChangedSignal("RunUiAudit"):Connect(function()
	local small, traps, total = 0, 0, 0
	local perGui: { [string]: number } = {}
	for _, d in playerGui:GetDescendants() do
		local gui = d:FindFirstAncestorOfClass("ScreenGui")
		local name = if gui then gui.Name else "?"
		if d:IsA("GuiButton") then
			total += 1
			perGui[name] = (perGui[name] or 0) + 1
			local size = d.AbsoluteSize
			if size.X > 0 and (size.X < 44 or size.Y < 44) then
				small += 1
				print(string.format("[UiAudit] small %s %dx%d", d:GetFullName(), size.X, size.Y))
			end
		elseif d:IsA("ScrollingFrame") and d.Visible and d.Selectable then
			traps += 1
			print(string.format("[UiAudit] scroll_trap %s", d:GetFullName()))
		end
	end
	for name, n in perGui do
		print("[UiAudit] gui", name, n, "buttons")
	end
	print(
		"[UiAudit] total",
		total,
		"small",
		small,
		"scrollTraps",
		traps,
		"viewport",
		workspace.CurrentCamera.ViewportSize
	)
end)
