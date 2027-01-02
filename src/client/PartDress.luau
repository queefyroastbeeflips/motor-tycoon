--!strict
-- PartDress: purely visual detail that follows a gray-box part on this screen only. Nothing here collides, can be
-- hit by a raycast or is seen by the server, so handling, prompts, towing and audits are unchanged.
--   PartDress.add(root, pieces)   pieces: { size, at (CFrame in root space), color | tint, material, shape, alpha }
--     tint = n copies the root's colour: n < 0 darker, n > 0 lighter (repaints and mutations carry over).
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

export type PieceSpec = {
	size: Vector3,
	at: CFrame,
	color: Color3?,
	tint: number?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	alpha: number?,
	shadow: boolean?,
	paletteKey: string?,
}

type DressedEntry = {
	parts: { BasePart },
	specs: { PieceSpec },
	connections: { RBXScriptConnection },
	last: CFrame?,
}

local PartDress = {}

local folder = Instance.new("Folder")
folder.Name = "ClientDressing"
folder.Parent = Workspace

local dressed: { [BasePart]: DressedEntry } = {}

local function shade(color: Color3, tint: number): Color3
	if tint < 0 then
		return color:Lerp(Color3.new(0, 0, 0), -tint)
	end
	return color:Lerp(Color3.new(1, 1, 1), tint)
end

local function paint(entry: DressedEntry, root: BasePart)
	local hidden = root.Transparency >= 0.99
	for i, part in entry.parts do
		local spec = entry.specs[i]
		part.Transparency = if hidden then 1 else math.max(spec.alpha or 0, root.Transparency)
		if spec.tint then
			part.Color = shade(root.Color, spec.tint)
		end
	end
end

local function place(entry: DressedEntry, root: BasePart)
	local base = root.CFrame
	local frames: { CFrame } = table.create(#entry.parts)
	for i, spec in entry.specs do
		frames[i] = base * spec.at
	end
	Workspace:BulkMoveTo(entry.parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	entry.last = base
end

function PartDress.remove(root: BasePart)
	local entry = dressed[root]
	if not entry then
		return
	end
	dressed[root] = nil
	for _, part in entry.parts do
		part:Destroy()
	end
	for _, connection in entry.connections do
		connection:Disconnect()
	end
end

function PartDress.add(root: BasePart, specs: { PieceSpec }): { BasePart }
	PartDress.remove(root)
	local entry: DressedEntry = {
		parts = {},
		specs = specs,
		connections = {},
		last = nil,
	}
	for i, spec in specs do
		local part = Instance.new("Part")
		part.Name = "Dressing"
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = spec.shadow ~= false
		part.Shape = spec.shape or Enum.PartType.Block
		part.Size = spec.size
		part.Material = spec.material or Enum.Material.SmoothPlastic
		part.Color = spec.color or root.Color
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = folder
		entry.parts[i] = part
	end
	dressed[root] = entry
	for _, property in { "Transparency", "Color" } do
		table.insert(
			entry.connections,
			root:GetPropertyChangedSignal(property):Connect(function()
				paint(entry, root)
			end)
		)
	end
	table.insert(
		entry.connections,
		root.AncestryChanged:Connect(function()
			if not root:IsDescendantOf(Workspace) then
				PartDress.remove(root)
			end
		end)
	)
	paint(entry, root)
	place(entry, root)
	return entry.parts
end

RunService.PreRender:Connect(function()
	for root, entry in dressed do
		if root.CFrame ~= entry.last then
			place(entry, root)
		end
	end
end)

return PartDress
