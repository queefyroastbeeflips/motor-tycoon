--!strict
-- WreckClassService (BUILD_QUEUE_V2 V2-14): road wrecks come back as different classes (Flags.wreckClasses, which
-- also needs partRarity and physicalParts, because the class only matters through the parts it drops).
-- A wreck's class is the "WreckClass" attribute, picked on the server. It only changes on an untouched wreck at home.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local WreckClasses = require(ReplicatedStorage.Shared.Config.WreckClasses)
local Flags = require(script.Parent.Parent.Flags)

local WreckClassService = {}

-- Event, night and radio wrecks stay Sedans.
local CLASSED = { CarWreck = true }
local PLAIN = "Sedan"

local rng = Random.new()

function WreckClassService.active(): boolean
	return Flags.enabled("wreckClasses")
		and Flags.enabled("partRarity")
		and Flags.enabled("physicalParts")
end

-- The class of this wreck, or nil when the feature is off or it has none.
function WreckClassService.classOf(object: Instance): string?
	if not WreckClassService.active() then
		return nil
	end
	local class = object:GetAttribute("WreckClass")
	return if typeof(class) == "string" and PartCatalog.CLASSES[class] then class else nil
end

-- Strip steps for this wreck; nil means use the salvage type's own number.
function WreckClassService.stages(object: Instance): number?
	local class = WreckClassService.classOf(object)
	return if class then PartCatalog.CLASSES[class].steps else nil
end

function WreckClassService.towLoad(object: Instance): number?
	local class = WreckClassService.classOf(object)
	local look = if class then WreckClasses.LOOKS[class] else nil
	return if look then look.tow else nil
end

local function nameLabel(model: Model, name: string)
	local body = model.PrimaryPart
	local gui = body and body:FindFirstChildOfClass("BillboardGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if body and gui and label then
		-- A mutation label is "<mutation> <wreck name> x<n>": swap only the name inside it.
		local old = model:GetAttribute("WreckName")
		local from = if typeof(old) == "string" then old else WreckClasses.LOOKS[PLAIN].name
		local at, to = string.find(label.Text, from, 1, true)
		if at and to then
			label.Text = string.sub(label.Text, 1, at - 1) .. name .. string.sub(label.Text, to + 1)
		end
		gui.StudsOffset = Vector3.new(0, body.Size.Y / 2 + 1.5, 0)
		local prompt = body:FindFirstChild("ProximityPrompt") :: ProximityPrompt?
		if prompt then
			prompt.ObjectText = name
		end
	end
	model:SetAttribute("WreckName", name)
end

-- Resizes the body without moving the ground under it.
local function dress(model: Model, class: string)
	local body = model.PrimaryPart
	local look = WreckClasses.LOOKS[class]
	if not body or not look then
		return
	end
	local lift = (look.size.Y - body.Size.Y) / 2
	body.Size = look.size
	body.CFrame += Vector3.new(0, lift, 0)
	local trim = model:FindFirstChild("MutationTrim") :: BasePart?
	if trim then
		trim.Size = Vector3.new(look.size.X + 0.2, 0.4, look.size.Z + 0.2)
		trim.CFrame = body.CFrame * CFrame.new(0, look.size.Y / 2 - 0.2, 0)
	end
	nameLabel(model, look.name)
end

local function untouched(model: Model): boolean
	return model:GetAttribute("Depleted") ~= true
		and model:GetAttribute("Away") ~= true
		and (model:GetAttribute("Stage") or 0) == 0
end

-- Gives an untouched wreck a class when the feature is on, and takes it away when it is off.
-- forced is for the Studio hook and respawns.
function WreckClassService.sync(model: Instance, forced: string?)
	if not model:IsA("Model") or not CLASSED[model:GetAttribute("SalvageType") :: any] then
		return
	end
	if not untouched(model) then
		return
	end
	local current = model:GetAttribute("WreckClass")
	if not WreckClassService.active() then
		if current ~= nil then
			model:SetAttribute("WreckClass", nil)
			dress(model, PLAIN)
		end
		return
	end
	if current ~= nil and not forced then
		return
	end
	local class = if forced
			and PartCatalog.CLASSES[forced]
			and WreckClasses.LOOKS[forced]
		then forced
		else WreckClasses.pick(rng:NextNumber())
	model:SetAttribute("WreckClass", class)
	dress(model, class)
end

-- A respawned wreck is a new one.
function WreckClassService.reroll(model: Instance)
	if model:GetAttribute("WreckClass") ~= nil then
		model:SetAttribute("WreckClass", nil)
		if model:IsA("Model") then
			dress(model, PLAIN)
		end
	end
	WreckClassService.sync(model)
end

function WreckClassService.start()
	task.spawn(function()
		while true do
			for _, model in CollectionService:GetTagged("Salvage") do
				WreckClassService.sync(model)
			end
			task.wait(1)
		end
	end)

	if RunService:IsStudio() then
		-- DevWreck(player, class): set the class of the nearest untouched road wreck.
		local hook = Instance.new("BindableEvent")
		hook.Name = "DevWreck"
		hook.Parent = game:GetService("ServerStorage")
		hook.Event:Connect(function(player: Player, class: string)
			local character = player.Character
			if not character then
				return
			end
			local here = character:GetPivot().Position
			local best: Model? = nil
			local distance = math.huge
			for _, model in CollectionService:GetTagged("Salvage") do
				if model:IsA("Model") and CLASSED[model:GetAttribute("SalvageType") :: any] then
					local d = (model:GetPivot().Position - here).Magnitude
					if d < distance and untouched(model) then
						best, distance = model, d
					end
				end
			end
			if best then
				WreckClassService.sync(best, class)
				local p = best:GetPivot().Position
				print("[DevWreck]", best:GetAttribute("WreckClass"), p.X, p.Y, p.Z)
			end
		end)
	end
end

return WreckClassService
