--!strict
-- One notification at a time, in received order, with duplicate bursts suppressed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local ToastQueue = require(script.Parent:WaitForChild("ToastQueue"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local gui = Instance.new("ScreenGui")
gui.Name = "Notifications"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local rest = UDim2.new(0.5, 0, 0, 10)
local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = rest
toast.Size = UDim2.new(0.8, 0, 0, 46)
toast.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
toast.TextColor3 = Color3.fromRGB(246, 246, 240)
toast.TextScaled = true
toast.TextWrapped = true
toast.Font = Enum.Font.GothamMedium
toast.Visible = false
toast.Parent = gui
Instance.new("UICorner").Parent = toast

local size = Instance.new("UISizeConstraint")
size.MaxSize = Vector2.new(520, 46)
size.Parent = toast
local textSize = Instance.new("UITextSizeConstraint")
textSize.MaxTextSize = 18
textSize.Parent = toast
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 4)
padding.PaddingBottom = UDim.new(0, 4)
padding.PaddingLeft = UDim.new(0, 10)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = toast

local edge = Instance.new("UIStroke")
edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
edge.Thickness = 1.5
edge.Parent = toast

local pending: { string } = {}
local active: string? = nil
local running = false

local function drain()
	while #pending > 0 do
		local text = table.remove(pending, 1)
		if not text then
			break
		end
		active = text
		toast.Text = text
		local tone = ToastQueue.tone(text)
		edge.Color = if tone == "positive"
			then Color3.fromRGB(120, 235, 150)
			elseif tone == "warning" then Color3.fromRGB(255, 110, 100)
			else Color3.fromRGB(235, 240, 255)
		edge.Transparency = if tone == "neutral" then 0.45 else 0.12
		if UiKit.reducedMotion() then
			toast.Position = rest
			toast.TextTransparency = 0
			toast.BackgroundTransparency = 0.08
			toast.Visible = true
		else
			toast.Position = rest - UDim2.fromOffset(0, 8)
			toast.TextTransparency = 1
			toast.BackgroundTransparency = 1
			toast.Visible = true
			TweenService:Create(toast, TweenInfo.new(0.16), {
				Position = rest,
				TextTransparency = 0,
				BackgroundTransparency = 0.08,
			}):Play()
		end
		task.wait(math.clamp(1.25 + #text / 44, 1.9, 4))
		toast.Visible = false
		active = nil
	end
	running = false
end

Remotes.get("Notify").OnClientEvent:Connect(function(text: unknown)
	if typeof(text) ~= "string" or not ToastQueue.push(pending, active, text) then
		return
	end
	if not running then
		running = true
		task.spawn(drain)
	end
end)
