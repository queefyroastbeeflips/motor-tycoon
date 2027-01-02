--!strict
-- First-time guidance beam (C63, flag guide): a thin beam from the player to the current objective while the player is a
-- new driver (same rule as the tutorial overlay: tier 0 or still before the first pickup). Hidden when the goal is within
-- reach, in reduced motion it does not scroll. Display only; GuideService publishes GuideTarget.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Motion = require(script.Parent:WaitForChild("Motion"))
local UiKit = require(script.Parent:WaitForChild("UiKit"))

local player = Players.LocalPlayer
local HIDE_WITHIN = 14
local MAX_RANGE = 600

local from = Instance.new("Attachment")
from.Name = "GuideBeamFrom"
local anchor = Instance.new("Part")
anchor.Name = "GuideBeamTarget"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Size = Vector3.one
local to = Instance.new("Attachment")
to.Parent = anchor

local beam = Instance.new("Beam")
beam.Name = "GuideBeam"
beam.Attachment0 = from
beam.Attachment1 = to
beam.Width0 = 0.6
beam.Width1 = 0.6
beam.FaceCamera = true
beam.LightEmission = 0.6
beam.Color = ColorSequence.new(UiKit.PALETTE.GOLD)
beam.Transparency = NumberSequence.new(0.35)
beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
beam.TextureMode = Enum.TextureMode.Wrap
beam.TextureLength = 4
beam.Enabled = false
beam.Parent = anchor

local function applyPalette()
	beam.Color = ColorSequence.new(UiKit.PALETTE.GOLD)
end

applyPalette()
UiKit.onPaletteChanged(applyPalette)

local clock = 0
RunService.Heartbeat:Connect(function(dt: number)
	clock += dt
	if clock < 0.2 then
		return
	end
	clock = 0
	local tierAttr = player:GetAttribute("Tier")
	local tier = if typeof(tierAttr) == "number" then tierAttr else 0
	local target = player:GetAttribute("GuideTarget")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local newDriver = tier < 1 or player:GetAttribute("NewDriver") == true
	local wantsBeam = player:GetAttribute("Setting_guidanceBeam") == true -- C72: off unless the player turns it on
	if
		not wantsBeam
		or not newDriver
		or typeof(target) ~= "Vector3"
		or not root
		or not root:IsA("BasePart")
	then
		beam.Enabled = false
		return
	end
	local distance = (target - root.Position).Magnitude
	if distance <= HIDE_WITHIN or distance > MAX_RANGE then
		beam.Enabled = false
		return
	end
	from.Parent = root
	anchor.Position = target + Vector3.new(0, 3, 0)
	anchor.Parent = Workspace
	beam.TextureSpeed = if Motion.isReduced(player) then 0 else 1.5
	beam.Enabled = true
end)
