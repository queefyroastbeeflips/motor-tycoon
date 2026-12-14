--!strict
-- Client entry point for the HUD, shop, contracts and yard controls.
-- All state-changing actions go to the server through remotes; the server validates everything.
-- Buttons are large (touch friendly). Input stays on ProximityPrompts: keyboard keys, matching gamepad buttons
-- (set in server Util/RateLimit) and tap on mobile.

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local Config = Shared:WaitForChild("Config")
local Shops = require(Config:WaitForChild("Shops"))
local IncomeRate = require(Config:WaitForChild("IncomeRate"))
local Machines = require(Config:WaitForChild("Machines"))
local Vehicles = require(Config:WaitForChild("Vehicles"))
local Tools = require(Config:WaitForChild("Tools"))
local Yard = require(Config:WaitForChild("Yard"))
local Build = require(Config:WaitForChild("Build"))
local PlacementPreview = require(script:WaitForChild("PlacementPreview"))
local Pricing = require(Config:WaitForChild("Pricing"))
local Objectives = require(Config:WaitForChild("Objectives"))
local DriveHudLayout = require(Config:WaitForChild("DriveHudLayout"))
local TruckHelpConfig = require(Config:WaitForChild("TruckHelp"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "MotorTycoonUI"
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- a panel draws over the HUD, children over their panel
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = playerGui

local UiKit = require(script:WaitForChild("UiKit"))
local UiTheme = require(script:WaitForChild("UiTheme"))
local formatMoney = UiKit.money

-- Every panel: dark charcoal glass with amber-orange top accent bar via UiTheme.
local function panelLook(panel: Frame)
	UiTheme.stylePanel(panel, { accent = true, radius = UiTheme.RADIUS.Panel, transparency = 0.05 })
end

-- Shop menu (responsive 2-column card grid on desktop, 1-column on phones) ----------------------
local shopFrame = Instance.new("Frame")
shopFrame.Name = "ShopModal"
shopFrame.AnchorPoint = Vector2.new(0.5, 0.5)
shopFrame.Position = UDim2.fromScale(0.5, 0.5)
shopFrame.Size = UDim2.fromOffset(680, 470)
shopFrame.Visible = false
shopFrame.Parent = gui
panelLook(shopFrame)

local shopHeader = Instance.new("Frame")
shopHeader.Name = "Header"
shopHeader.Position = UDim2.fromOffset(0, 4)
shopHeader.Size = UDim2.new(1, 0, 0, 52)
shopHeader.BackgroundTransparency = 1
UiTheme.markStyled(shopHeader)
shopHeader.Parent = shopFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -170, 0, 34)
title.Position = UDim2.fromOffset(18, 10)
title.BackgroundTransparency = 1
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = UiTheme.COLOR.TextPrimary
title.TextScaled = true
title.Font = UiTheme.FONT.Display
UiTheme.markStyled(title)
title.Parent = shopHeader
local titleLimit = Instance.new("UITextSizeConstraint")
titleLimit.MaxTextSize = 24
titleLimit.Parent = title

local shopTierBadge = Instance.new("TextLabel")
shopTierBadge.Name = "TierBadge"
shopTierBadge.AnchorPoint = Vector2.new(1, 0.5)
shopTierBadge.Position = UDim2.new(1, -64, 0.5, 0)
shopTierBadge.Size = UDim2.fromOffset(78, 28)
shopTierBadge.BackgroundColor3 = UiTheme.COLOR.CardBg
shopTierBadge.TextColor3 = UiTheme.COLOR.Amber
shopTierBadge.Font = UiTheme.FONT.Heading
shopTierBadge.TextSize = 13
shopTierBadge.Text = "TIER 0"
UiTheme.markStyled(shopTierBadge)
UiTheme.corner(shopTierBadge, 6)
UiTheme.stroke(shopTierBadge, UiTheme.COLOR.Amber, 1.1, 0.45)
shopTierBadge.Parent = shopHeader

local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0.5)
closeButton.Size = UDim2.fromOffset(44, 44)
closeButton.Position = UDim2.new(1, -10, 0.5, 0)
closeButton.Text = "X"
closeButton.TextScaled = true
UiTheme.styleButton(closeButton, "ghost")
closeButton.Parent = shopHeader
do
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 18
	limit.Parent = closeButton
end
closeButton.Activated:Connect(function()
	shopFrame.Visible = false
end)

local shopDivider = UiTheme.divider(shopFrame, "HeaderDivider")
shopDivider.Position = UDim2.fromOffset(16, 58)
shopDivider.Size = UDim2.new(1, -32, 0, 1)

local list = Instance.new("ScrollingFrame")
list.Name = "ShopGrid"
list.Position = UDim2.fromOffset(14, 66)
list.Size = UDim2.new(1, -28, 1, -106)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = UiTheme.COLOR.Amber
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
UiTheme.markStyled(list)
list.Parent = shopFrame

local gridPad = Instance.new("UIPadding")
gridPad.PaddingTop = UDim.new(0, 4)
gridPad.PaddingBottom = UDim.new(0, 8)
gridPad.PaddingLeft = UDim.new(0, 2)
gridPad.PaddingRight = UDim.new(0, 8)
gridPad.Parent = list

local layout = Instance.new("UIGridLayout")
layout.CellPadding = UDim2.fromOffset(10, 10)
layout.CellSize = UDim2.new(0.5, -5, 0, 118)
layout.FillDirectionMaxCells = 2
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local function updateShopColumns()
	local cols = if shopFrame.AbsoluteSize.X >= 500 then 2 else 1
	layout.FillDirectionMaxCells = cols
	layout.CellSize = UDim2.new(1 / cols, if cols == 2 then -5 else 0, 0, 118)
end
shopFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateShopColumns)

local rumorBar = Instance.new("TextLabel")
rumorBar.Name = "RumorFooter"
rumorBar.AnchorPoint = Vector2.new(0.5, 1)
rumorBar.Position = UDim2.new(0.5, 0, 1, -8)
rumorBar.Size = UDim2.new(1, -32, 0, 26)
rumorBar.BackgroundTransparency = 1
rumorBar.TextWrapped = true
rumorBar.TextScaled = true
rumorBar.TextXAlignment = Enum.TextXAlignment.Left
rumorBar.Font = UiTheme.FONT.Body
rumorBar.TextColor3 = UiTheme.COLOR.TextMuted
rumorBar.Text = ""
UiTheme.markStyled(rumorBar)
rumorBar.Parent = shopFrame
local rumorBarLimit = Instance.new("UITextSizeConstraint")
rumorBarLimit.MaxTextSize = 13
rumorBarLimit.Parent = rumorBar

local function displayName(itemId: string): string
	local machine = Machines[itemId]
	if machine then
		return machine.displayName
	end
	local vehicle = Vehicles[itemId]
	if vehicle then
		return vehicle.displayName
	end
	local tool = Tools[itemId]
	if tool then
		return tool.name
	end
	return itemId
end

local refreshShop: () -> () = function() end

local function renderShop(shopId: string)
	local shop = Shops[shopId]
	if not shop then
		return
	end
	local refreshRows: { (number, number?) -> () } = {}
	list.CanvasPosition = Vector2.zero
	for _, child in list:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local rowIndex = 0
	for _, item in shop.items do
		if item.needsParts and ReplicatedStorage:GetAttribute("PartsActive") ~= true then
			continue
		end
		if item.needsRestore and ReplicatedStorage:GetAttribute("RestoreActive") ~= true then
			continue
		end
		if item.needsWinch and ReplicatedStorage:GetAttribute("WinchActive") ~= true then
			continue
		end
		-- One-off items (vehicles, tools) can be owned once; machines can be bought repeatedly.
		local owned = item.kind ~= "Machine"
			and player:GetAttribute("Owned_" .. item.itemId) == true
		local needTier = if item.stock == "Restricted" then (item.unlockTier or 0) else 0
		local toolInfo = Tools[item.itemId]

		local row = Instance.new("Frame")
		row.Name = "Card_" .. item.itemId
		rowIndex += 1
		row.LayoutOrder = rowIndex + (if owned then 1000 else 0)
		UiTheme.styleCard(row, UiTheme.RADIUS.Card)
		row.Parent = list

		-- Header row inside card: item title + tier badge
		local nameLabel = Instance.new("TextLabel")
		nameLabel.Position = UDim2.fromOffset(12, 8)
		nameLabel.Size = UDim2.new(1, -88, 0, 22)
		nameLabel.BackgroundTransparency = 1
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextColor3 = UiTheme.COLOR.TextPrimary
		nameLabel.TextScaled = true
		nameLabel.Font = UiTheme.FONT.Heading
		nameLabel.Text = string.upper(displayName(item.itemId))
		UiTheme.markStyled(nameLabel)
		nameLabel.Parent = row
		local nameLimit = Instance.new("UITextSizeConstraint")
		nameLimit.MaxTextSize = 15
		nameLimit.Parent = nameLabel

		local tierPill = Instance.new("TextLabel")
		tierPill.Name = "TierPill"
		tierPill.AnchorPoint = Vector2.new(1, 0)
		tierPill.Position = UDim2.new(1, -10, 0, 8)
		tierPill.Size = UDim2.fromOffset(62, 22)
		tierPill.BackgroundColor3 = UiTheme.COLOR.PanelBg
		tierPill.Font = UiTheme.FONT.Heading
		tierPill.TextSize = 11
		local tierColor = if needTier >= 3
			then UiTheme.COLOR.Tier3
			elseif needTier == 2 then UiTheme.COLOR.Tier2
			else UiTheme.COLOR.Tier1
		tierPill.TextColor3 = tierColor
		tierPill.Text = if needTier > 0 then ("TIER " .. tostring(needTier)) else string.upper(item.kind)
		UiTheme.markStyled(tierPill)
		UiTheme.corner(tierPill, 5)
		UiTheme.stroke(tierPill, tierColor, 1, 0.45)
		tierPill.Parent = row

		-- Left icon tile
		local iconTile = Instance.new("Frame")
		iconTile.Name = "IconTile"
		iconTile.Position = UDim2.fromOffset(12, 36)
		iconTile.Size = UDim2.fromOffset(58, 58)
		iconTile.BackgroundColor3 = UiTheme.COLOR.InputBg
		iconTile.BorderSizePixel = 0
		UiTheme.markStyled(iconTile)
		UiTheme.corner(iconTile, 8)
		UiTheme.stroke(iconTile, UiTheme.COLOR.BorderSubtle, 1, 0.65)
		iconTile.Parent = row
		local glyph = string.sub(displayName(item.itemId), 1, 1)
		local itemIcon = UiTheme.icon(iconTile, item.itemId, glyph, 42, UiTheme.COLOR.Amber)
		itemIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		itemIcon.Position = UDim2.fromScale(0.5, 0.5)

		-- Short blurb above price/actions
		if toolInfo then
			local blurb = Instance.new("TextLabel")
			blurb.Position = UDim2.fromOffset(80, 34)
			blurb.Size = UDim2.new(1, -90, 0, 26)
			blurb.BackgroundTransparency = 1
			blurb.TextXAlignment = Enum.TextXAlignment.Left
			blurb.TextYAlignment = Enum.TextYAlignment.Top
			blurb.TextWrapped = true
			blurb.TextScaled = true
			blurb.Font = UiTheme.FONT.Subtle
			blurb.TextColor3 = UiTheme.COLOR.TextSecondary
			blurb.Text = toolInfo.blurb
			UiTheme.markStyled(blurb)
			blurb.Parent = row
			local blurbLimit = Instance.new("UITextSizeConstraint")
			blurbLimit.MaxTextSize = 12
			blurbLimit.Parent = blurb
		end

		-- Price label
		local detail = Instance.new("TextLabel")
		detail.Position = UDim2.new(0, 80, 1, -44)
		detail.Size = UDim2.new(1, -214, 0, 34)
		detail.BackgroundTransparency = 1
		detail.TextXAlignment = Enum.TextXAlignment.Left
		detail.TextColor3 = UiTheme.COLOR.Amber
		detail.TextScaled = true
		detail.Font = UiTheme.FONT.Display
		UiTheme.markStyled(detail)
		detail.Parent = row
		local detailLimit = Instance.new("UITextSizeConstraint")
		detailLimit.MaxTextSize = 17
		detailLimit.Parent = detail

		-- Pin button (44x44 touch target)
		local pin = Instance.new("TextButton")
		pin.Name = "Pin"
		pin.AnchorPoint = Vector2.new(1, 1)
		pin.Size = UDim2.fromOffset(44, 44)
		pin.Position = UDim2.new(1, -96, 1, -8)
		pin.TextSize = 12
		UiTheme.styleButton(pin, "ghost")
		pin.Parent = row
		pin.Activated:Connect(function()
			local isPinned = player:GetAttribute("PinnedGoal") == item.itemId
			Remotes.get("PinGoal"):FireServer(if isPinned then "" else item.itemId)
		end)

		-- Primary BUY button
		local buy = Instance.new("TextButton")
		buy.Name = "Buy"
		buy.AnchorPoint = Vector2.new(1, 1)
		buy.Size = UDim2.fromOffset(80, 44)
		buy.Position = UDim2.new(1, -10, 1, -8)
		buy.TextScaled = true
		UiTheme.styleButton(buy, "primary")
		buy.Parent = row
		local size = Instance.new("UITextSizeConstraint")
		size.MaxTextSize = 15
		size.Parent = buy

		local canBuy = false
		local displayedPrice = item.price
		buy.Activated:Connect(function()
			if canBuy then
				Remotes.get("Purchase"):FireServer(shopId, item.itemId, displayedPrice)
			end
		end)
		table.insert(refreshRows, function(tier, balance)
			local nowOwned = item.kind ~= "Machine"
				and player:GetAttribute("Owned_" .. item.itemId) == true
			local locked = tier < needTier
			local ownedCount = player:GetAttribute("MachineCount_" .. item.itemId)
			local price = Pricing.price(
				item.kind,
				item.price,
				if typeof(ownedCount) == "number" then ownedCount else 0
			)
			displayedPrice = price
			local short = if balance then math.max(0, price - balance) else 0
			local isPinned = player:GetAttribute("PinnedGoal") == item.itemId
			canBuy = not nowOwned and not locked and balance ~= nil and short == 0
			if
				(GuiService.SelectedObject == pin and nowOwned)
				or (GuiService.SelectedObject == buy and not canBuy)
			then
				GuiService.SelectedObject = if not nowOwned then pin else closeButton
			end
			row.BackgroundColor3 = if nowOwned
				then UiTheme.COLOR.PanelBgAlt
				else UiTheme.COLOR.CardBg
			pin.Visible = not nowOwned
			pin.Text = if isPinned then "PINNED" else "PIN"
			if isPinned then
				UiTheme.styleButton(pin, "amber")
				pin.BackgroundColor3 = UiTheme.COLOR.Amber
				pin.TextColor3 = UiTheme.COLOR.TextDark
			else
				UiTheme.styleButton(pin, "ghost")
			end
			detail.Text = if nowOwned
				then "OWNED"
				else formatMoney(price)
			detail.TextColor3 = if nowOwned then UiTheme.COLOR.TextMuted else UiTheme.COLOR.Amber
			buy.Selectable = canBuy
			if nowOwned or locked or balance == nil then
				buy.Text = if nowOwned then "OWNED" elseif locked then ("TIER " .. needTier) else "..."
				UiTheme.styleButton(buy, "disabled")
				return
			end
			if short > 0 then
				buy.Text = formatMoney(short) .. " SHORT"
				UiTheme.styleButton(buy, "amber")
			else
				buy.Text = "BUY"
				UiTheme.styleButton(buy, "primary")
			end
		end)
	end
	-- This week's counter gossip in the dedicated footer bar so card grid geometry stays aligned.
	local rumor = require(Config:WaitForChild("Rumors")).forShop(shopId, os.time())
	rumorBar.Text = if rumor then ("\u{201C}" .. rumor .. "\u{201D}") else ""
	rumorBar.Visible = rumor ~= nil
	list.Size = UDim2.new(1, -28, 1, if rumor then -106 else -78)
	updateShopColumns()

	refreshShop = function()
		local tierValue = player:GetAttribute("Tier")
		local tier = if typeof(tierValue) == "number" then tierValue else 0
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		local balance = if money and money:IsA("IntValue") then money.Value else nil
		title.Text = string.upper(shop.displayName)
		shopTierBadge.Text = "TIER " .. tostring(tier)
		for _, refresh in refreshRows do
			refresh(tier, balance)
		end
	end
	refreshShop()
end
local function openShop(shopId: string)
	if not Shops[shopId] then
		return
	end
	renderShop(shopId)
	shopFrame.Visible = true
end

Remotes.get("OpenShop").OnClientEvent:Connect(function(shopId: unknown)
	if typeof(shopId) == "string" then
		openShop(shopId)
	end
end)

do
	local queued = false
	local function updateShop()
		if not shopFrame.Visible or queued then
			return
		end
		queued = true
		task.defer(function()
			queued = false
			if shopFrame.Visible then
				refreshShop()
			end
		end)
	end
	player.AttributeChanged:Connect(function(name: string)
		if
			name == "Tier"
			or name == "PinnedGoal"
			or string.sub(name, 1, 6) == "Owned_"
			or string.sub(name, 1, 13) == "MachineCount_"
		then
			updateShop()
		end
	end)
	task.spawn(function()
		local stats = player:WaitForChild("leaderstats", 30)
		local money = stats and stats:WaitForChild("Money", 15)
		if money and money:IsA("IntValue") then
			money.Changed:Connect(updateShop)
			updateShop()
		end
	end)
end

-- HUD: carry / truck weight -----------------------------------------------------------------
local hud = Instance.new("Frame")
hud.Name = "CarryHud" -- YardPrompts hides it on phones while the office prompts are up
hud.ZIndex = 0 -- open panels (shop, contracts) draw over it
hud.AnchorPoint = Vector2.new(0.5, 1)
hud.Position = UDim2.new(0.5, 0, 1, -8)
hud.Size = UDim2.fromOffset(560, 40)
hud.Parent = gui
local refreshHud = require(script:WaitForChild("HudBar")).build(hud)

task.spawn(function()
	while true do
		local carry = player:GetAttribute("CarryWeight") or 0
		local limit = player:GetAttribute("CarryLimit") or 0
		-- The player list is hidden on phones, so money is shown here too.
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		-- Any of the player's vehicles (StarterPickup_, HeavyPickup_, Offroad4x4_ ...) has CargoCapacity.
		local truck: Instance? = nil
		for _, child in CollectionService:GetTagged(TruckHelpConfig.TRUCK_TAG) do
			if
				child:IsA("Model")
				and child:GetAttribute("OwnerUserId") == player.UserId
				and child:GetAttribute("CargoCapacity") ~= nil
			then
				truck = child
				break
			end
		end
		local notes: { string } = {}
		local load = nil
		if truck then
			load = {
				used = (truck:GetAttribute("CargoWeight") or 0) :: number,
				limit = (truck:GetAttribute("CargoCapacity") or 0) :: number,
				-- "in reach": selling and jobs can use the load from here
				inReach = player:GetAttribute("TruckInReach") == true,
			}
			if truck:GetAttribute("InMud") == true then
				table.insert(notes, "MUD")
			end
		end
		local weather = Workspace:GetAttribute("Weather")
		if typeof(weather) == "string" and weather ~= "Clear" then
			table.insert(notes, string.upper(weather))
		end
		if Workspace:GetAttribute("ScrapRush") == true then
			local left = (Workspace:GetAttribute("ScrapRushEndsAt") or 0) - os.time()
			table.insert(
				notes,
				string.format("RUSH %d:%02d", math.max(0, left) // 60, math.max(0, left) % 60)
			)
		end
		local ping = player:GetAttribute("DetectorPing")
		if typeof(ping) == "string" and ping ~= "" then
			table.insert(notes, "Detector: " .. ping)
		end
		-- The balance and save status replicate independently. Keep the status visible during a fast rejoin.
		local saveState = player:GetAttribute("SaveStatus")
		local saveStatus = if saveState == "ready" then nil
			elseif saveState == "retrying" then "Waiting for your save..."
			elseif saveState == "unavailable" then "Save unavailable. Please rejoin."
			else "Loading your save..."
		refreshHud({
			money = if saveState == "ready"
					and player:GetAttribute("CarryLimit") ~= nil
					and money
					and money:IsA("IntValue")
				then money.Value
				else nil,
			carry = { used = carry :: number, limit = limit :: number },
			truck = load,
			extra = if player:GetAttribute("PlacingMachine") == true then "" else table.concat(notes, "  |  "),
			saveStatus = saveStatus,
		})
		task.wait(0.4)
	end
end)

-- Objective line (top, under the toast) ------------------------------------------------------------
local objective = Instance.new("TextLabel")
objective.AnchorPoint = Vector2.new(0.5, 0)
objective.Position = UDim2.new(0.5, 0, 0, 62)
objective.Size = UDim2.new(0.6, 0, 0, 30)
objective.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
objective.BackgroundTransparency = 0.05 -- nearly solid: shop signs behind it must not read through
objective.TextColor3 = Color3.new(1, 1, 1)
objective.TextScaled = true
objective.Font = Enum.Font.GothamMedium
objective.Visible = false
objective.ZIndex = 0 -- open panels (shop, codex, contracts) draw over it, like the HUD bar
objective.Parent = gui
local objectiveCorner = Instance.new("UICorner")
objectiveCorner.CornerRadius = UDim.new(0, 8)
objectiveCorner.Parent = objective
do
	-- On a wide screen 60 percent is a huge bar over the shop row: cap it.
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(560, 44)
	cap.Parent = objective
end
do
	-- Gold edge, as on the welcome card: this line is the thing to follow.
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = Color3.fromRGB(255, 205, 60)
	edge.Thickness = 2
	edge.Parent = objective
	local air = Instance.new("UIPadding")
	air.PaddingTop = UDim.new(0, 3)
	air.PaddingBottom = UDim.new(0, 3)
	air.PaddingLeft = UDim.new(0, 12)
	air.PaddingRight = UDim.new(0, 12)
	air.Parent = objective
end

-- Counted goals show how far along they are, so "save $400" is not a guess.
local goalText = ""
local goalId = ""
local upgrade: { price: number, needEarned: number? }? = nil
-- Goals that are a purchase: what to save for.
local SAVING: { [string]: { shop: string, item: string } } = {
	buy_machine = { shop = "IronworksEquipment", item = "SortingConveyor" },
	buy_trailer = { shop = "CountyTrailerSales", item = "UtilityTrailer" },
	buy_press = { shop = "IronworksEquipment", item = "MetalPress" },
}
local function goalProgress(): string
	local saving = SAVING[goalId]
	if goalId == "upgrade" and upgrade then
		local earned = player:GetAttribute("TotalEarned")
		local made = if typeof(earned) == "number" then earned else 0
		local rate = player:GetAttribute("IncomePerMin")
		local perMinute = if typeof(rate) == "number" then rate else nil
		if upgrade.needEarned then
			local eta = IncomeRate.describe(upgrade.needEarned - made, perMinute)
			return string.format(
				"  [earn %s / %s to unlock%s]",
				formatMoney(made),
				formatMoney(upgrade.needEarned),
				if eta then ", " .. eta else ""
			)
		end
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		if money and money:IsA("IntValue") then
			if money.Value >= upgrade.price then
				return "  [you can afford it!]"
			end
			local eta = IncomeRate.describe(upgrade.price - money.Value, perMinute)
			return string.format(
				"  [%s / %s%s]",
				formatMoney(money.Value),
				formatMoney(upgrade.price),
				if eta then ", " .. eta else ""
			)
		end
	elseif saving then
		local stats = player:FindFirstChild("leaderstats")
		local money = stats and stats:FindFirstChild("Money")
		for _, item in Shops[saving.shop].items do
			if item.itemId == saving.item and money and money:IsA("IntValue") then
				if money.Value >= item.price then
					return "  [you can afford it!]"
				end
				return string.format(
					"  [%s / %s]",
					formatMoney(money.Value),
					formatMoney(item.price)
				)
			end
		end
	elseif goalId == "process" then
		local scrap = player:GetAttribute("Inv_MixedScrap")
		local have = if typeof(scrap) == "number" then scrap else 0
		if have >= 10 then
			local mode = UiKit.inputMode()
			if mode == "keyboard" then
				return "  [hold E at your machine]"
			elseif mode == "gamepad" then
				return "  [hold X at your machine]"
			end
			return "  [hold the button at your machine]"
		end
		return string.format("  [scrap %d / 10]", have)
	elseif goalId == "reach_tier1" then
		local earned = player:GetAttribute("TotalEarned")
		return string.format(
			"  [%s / $1,500]",
			formatMoney(if typeof(earned) == "number" then earned else 0)
		)
	end
	return ""
end
local function refreshObjective()
	local intro = player:GetAttribute("ShortDriveHint")
	objective.Visible = (goalText ~= "" or typeof(intro) == "string")
		and not UiKit.hasOpenPanel()
		and player:GetAttribute("PlacingMachine") ~= true
		and player:GetAttribute("BuildingYard") ~= true
	if objective.Visible then
		local hint = if goalId == "get_pickup" or goalId == "haul" or goalId == "sell_load" or goalId == "process"
			then player:GetAttribute("GuideHaulHint")
			else nil
		objective.Text = if typeof(hint) == "string" then hint
			elseif typeof(intro) == "string" then intro
			else goalText .. goalProgress()
	end
end
for _, attribute in { "GuideHaulHint", "ShortDriveHint", "PlacingMachine", "BuildingYard" } do
	player:GetAttributeChangedSignal(attribute):Connect(refreshObjective)
end
task.spawn(function()
	while true do
		refreshObjective()
		task.wait(0.3)
	end
end)

Remotes.get("Objective").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		return
	end
	local s = state :: any
	if typeof(s.upgrade) == "table" then
		local up = s.upgrade
		upgrade = { price = up.price, needEarned = up.needEarned }
		goalId = "upgrade"
		goalText = if up.needEarned
			then string.format(
				"%s: reach a higher tier to unlock the %s",
				if up.pinned then "Pinned" else "Next",
				up.name
			)
			else string.format(
				"%s: %s at %s",
				if up.pinned then "Pinned goal" else "Next upgrade",
				up.name,
				up.shopName
			)
		player:SetAttribute("GoalIndex", nil)
	elseif typeof(s.text) == "string" then
		local goal: string = s.text
		-- A phone has no E key and no mouse: say what the finger does.
		if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
			goal = (goal:gsub("Hold E on", "Hold the button on"))
			goal = (goal:gsub("click the ground", "tap the ground"))
		end
		goalText = if UserInputService.TouchEnabled then goal else string.format("Goal %d/%d: %s", s.index, s.total, goal)
		goalId = if Objectives[s.index] then Objectives[s.index].id else ""
		player:SetAttribute("GoalIndex", s.index) -- read by Starter (welcome card); local only
	else
		goalText = ""
		goalId = ""
		player:SetAttribute("GoalIndex", nil)
	end
	refreshObjective()
end)

-- The HUD may finish loading after the server's first objective update.
local function requestObjective()
	if player:GetAttribute("SaveStatus") == "ready" then
		Remotes.get("RequestObjective"):FireServer()
	end
end
player:GetAttributeChangedSignal("SaveStatus"):Connect(requestObjective)
requestObjective()

-- Yard: panel + grid placement ----------------------------------------------------------------
local unplaced: { [string]: number } = {}
local placing: { machineId: string, rot: number, w: number, d: number, cx: number, cz: number }? =
	nil
local ghost: Part? = nil

local yardButton = Instance.new("TextButton")
yardButton.Name = "YardButton"
yardButton.AnchorPoint = Vector2.new(0, 1)
yardButton.Position = UDim2.new(0, 10, 1, -10)
yardButton.Size = UDim2.fromOffset(110, 48)
yardButton.BackgroundColor3 = Color3.fromRGB(60, 110, 70)
yardButton.Text = "Yard"
yardButton.TextColor3 = Color3.new(1, 1, 1)
yardButton.TextScaled = true
yardButton.Font = Enum.Font.GothamBold
yardButton.Parent = gui
local ybCorner = Instance.new("UICorner")
ybCorner.CornerRadius = UDim.new(0, 8)
ybCorner.Parent = yardButton

local yardPanel = Instance.new("Frame")
yardPanel.Name = "YardPanel"
yardPanel.AnchorPoint = Vector2.new(0, 1)
yardPanel.Position = UDim2.new(0, 10, 1, -64)
yardPanel.Size = UDim2.fromOffset(300, 220)
yardPanel.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
yardPanel.Visible = false
yardPanel.Parent = gui
panelLook(yardPanel)
local ypCorner = Instance.new("UICorner")
ypCorner.CornerRadius = UDim.new(0, 10)
ypCorner.Parent = yardPanel
local yardList = Instance.new("ScrollingFrame")
yardList.Position = UDim2.fromOffset(8, 54)
yardList.Size = UDim2.new(1, -16, 1, -62)
do
	local yardTitle = Instance.new("TextLabel")
	yardTitle.Name = "YardTitle"
	yardTitle.Position = UDim2.fromOffset(12, 4)
	yardTitle.Size = UDim2.new(1, -68, 0, 44)
	yardTitle.BackgroundTransparency = 1
	yardTitle.TextXAlignment = Enum.TextXAlignment.Left
	yardTitle.TextColor3 = Color3.fromRGB(255, 205, 60)
	yardTitle.Font = Enum.Font.GothamBold
	yardTitle.TextSize = 18
	yardTitle.Text = "Your machines"
	yardTitle.Parent = yardPanel
end
yardList.BackgroundTransparency = 1
yardList.ScrollBarThickness = 6
yardList.AutomaticCanvasSize = Enum.AutomaticSize.Y
yardList.CanvasSize = UDim2.new()
yardList.Parent = yardPanel
local yardLayout = Instance.new("UIListLayout")
yardLayout.Padding = UDim.new(0, 6)
yardLayout.SortOrder = Enum.SortOrder.LayoutOrder
yardLayout.Parent = yardList

-- Rotate / cancel bar (touch friendly) shown while placing.
local placeBar = Instance.new("Frame")
placeBar.AnchorPoint = Vector2.new(0.5, 1)
placeBar.Position = UDim2.new(0.5, 0, 1, -48)
placeBar.Size = UDim2.new(0.9, 0, 0, 52)
placeBar.BackgroundTransparency = 1
placeBar.Visible = false
placeBar.Parent = gui
local placeLimit = Instance.new("UISizeConstraint")
placeLimit.MaxSize = Vector2.new(320, 52)
placeLimit.Parent = placeBar
-- Placement input (planner Q28): where a tap put the ghost; nil means screen centre.
local touchPoint: Vector2? = nil
local placeHint = Instance.new("TextLabel")
placeHint.Size = UDim2.new(1, 0, 0, 20)
placeHint.Position = UDim2.fromOffset(0, -22)
placeHint.BackgroundTransparency = 1
placeHint.TextColor3 = Color3.new(1, 1, 1)
placeHint.TextStrokeTransparency = 0.5
placeHint.TextScaled = true
placeHint.Font = Enum.Font.Gotham
placeHint.Text = "Click/tap to place  |  R rotate  |  Esc cancel"
placeHint.Parent = placeBar

local function barButton(text: string, column: number, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1 / 3, -6, 0, 48)
	b.Position = UDim2.new(column / 3, 3, 0, 0)
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextScaled = true
	b.Font = Enum.Font.GothamBold
	b.Parent = placeBar
	return b
end
local rotateButton = barButton("Rotate", 0, Color3.fromRGB(70, 90, 160))
local cancelButton = barButton("Cancel", 2, Color3.fromRGB(150, 50, 50))
local confirmButton = barButton("Place", 1, Color3.fromRGB(50, 140, 80))

local function myPlot(): Model?
	local plot = Workspace:FindFirstChild("Yard_" .. player.UserId)
	return if plot and plot:IsA("Model") then plot else nil
end

local placeRequestId = 0
local pendingPlacement: number? = nil
local priorPromptEnabled: boolean? = nil

local function stopPlacing()
	ContextActionService:UnbindAction("MotorPlacement")
	if priorPromptEnabled ~= nil then
		ProximityPromptService.Enabled = priorPromptEnabled
		priorPromptEnabled = nil
	end
	pendingPlacement = nil
	player:SetAttribute("PlacingMachine", false)
	placing = nil
	placeBar.Visible = false
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
end

local function rotatePlacing()
	local p = placing
	if not p or pendingPlacement then
		return
	end
	local def = Machines[p.machineId]
	p.rot = (p.rot + 1) % 4
	p.w, p.d = Yard.footprint(def.footprint, p.rot)
	if ghost then
		ghost:SetAttribute("Valid", false)
	end
end

local updatePlacement: () -> ()

local function confirmPlacing()
	if pendingPlacement then
		return
	end
	updatePlacement()
	local p = placing
	local plot = myPlot()
	-- A red ghost stays put so the player can move it instead of losing placement mode.
	if
		pendingPlacement
		or not p
		or not plot
		or not ghost
		or ghost:GetAttribute("Valid") ~= true
	then
		return
	end
	placeRequestId += 1
	local request = placeRequestId
	pendingPlacement = request
	Remotes.get("PlaceMachine"):FireServer(p.machineId, p.cx, p.cz, p.rot, request)
	task.delay(4, function()
		if pendingPlacement == request then
			pendingPlacement = nil
		end
	end)
end
confirmButton.Activated:Connect(confirmPlacing)
player.CharacterRemoving:Connect(function()
	if placing then
		stopPlacing()
	end
end)
Remotes.get("PlaceMachineResult").OnClientEvent
	:Connect(function(request: unknown, accepted: unknown)
		if pendingPlacement == nil or pendingPlacement ~= request then
			return
		end
		pendingPlacement = nil
		if accepted == true then
			stopPlacing()
		end
	end)

-- Called when placement starts. On a controller A, B and R1 belong to placement until it ends, and prompts are hidden so
-- a nearby machine cannot take the same button (or a stray tap).
local function beginPlacing()
	touchPoint = nil
	player:SetAttribute("PlacingMachine", true)
	priorPromptEnabled = ProximityPromptService.Enabled
	ProximityPromptService.Enabled = false
	GuiService.SelectedObject = nil
	ContextActionService:BindActionAtPriority(
		"MotorPlacement",
		function(_name: string, state: Enum.UserInputState, input: InputObject)
			if state == Enum.UserInputState.Begin then
				if input.KeyCode == Enum.KeyCode.ButtonA then
					confirmPlacing()
				elseif input.KeyCode == Enum.KeyCode.ButtonB then
					stopPlacing()
				elseif input.KeyCode == Enum.KeyCode.ButtonR1 then
					rotatePlacing()
				end
			end
			return Enum.ContextActionResult.Sink
		end,
		false,
		3000,
		Enum.KeyCode.ButtonA,
		Enum.KeyCode.ButtonB,
		Enum.KeyCode.ButtonR1
	)
end

local function refreshYardList()
	if not yardPanel.Visible then
		return
	end
	for _, child in yardList:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	local message: string? = nil
	if player:GetAttribute("YardWaiting") == true then
		message = "All yards are full. Your plot will be ready when one opens."
	elseif not myPlot() then
		message = if player:GetAttribute("SaveStatus") == "ready"
			then "Use the Yard Office to travel to your yard before placing machines."
			else "Your yard will be ready after your save loads."
	end
	local items = {}
	if not message then
		for machineId in unplaced do
			if Machines[machineId] then
				table.insert(items, machineId)
			end
		end
		table.sort(items, function(a, b)
			return Machines[a].displayName < Machines[b].displayName
		end)
	end
	for index, machineId in items do
		local def = Machines[machineId]
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -6, 0, 52)
		row.LayoutOrder = index
		row.BackgroundColor3 = Color3.fromRGB(46, 52, 66)
		row.Parent = yardList
		local name = Instance.new("TextLabel")
		name.Size = UDim2.new(1, -110, 1, 0)
		name.Position = UDim2.fromOffset(8, 0)
		name.BackgroundTransparency = 1
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.TextColor3 = Color3.new(1, 1, 1)
		name.TextScaled = true
		name.Font = Enum.Font.GothamBold
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 17
		limit.Parent = name
		name.Text = string.format("%s x%d", def.displayName, unplaced[machineId])
		name.Parent = row
		local place = Instance.new("TextButton")
		place.Size = UDim2.fromOffset(92, 44)
		place.Position = UDim2.new(1, -98, 0, 4)
		place.BackgroundColor3 = Color3.fromRGB(50, 140, 80)
		place.Text = "Place"
		place.TextColor3 = Color3.new(1, 1, 1)
		place.TextScaled = true
		place.Parent = row
		place.Activated:Connect(function()
			if not myPlot() or player:GetAttribute("BuildingYard") == true then
				return
			end
			stopPlacing()
			local w, d = Yard.footprint(def.footprint, 0)
			placing = { machineId = machineId, rot = 0, w = w, d = d, cx = 0, cz = 0 }
			local preview = Instance.new("Part")
			preview.Name = "PlacementGhost"
			preview.Anchored = true
			preview.CanCollide = false
			preview.CanQuery = false
			preview.Transparency = 0.5
			preview.Material = Enum.Material.Neon
			ghost = preview
			preview.Parent = Workspace
			yardPanel.Visible = false
			placeBar.Visible = true
			beginPlacing()
		end)
	end
	if #items == 0 then
		local empty = Instance.new("TextLabel")
		empty.Size = UDim2.new(1, -6, 0, 60)
		empty.BackgroundTransparency = 1
		empty.TextColor3 = Color3.fromRGB(200, 200, 200)
		empty.TextWrapped = true
		empty.TextScaled = true
		empty.Font = Enum.Font.Gotham
		empty.Text = message or "No machines to place. Buy some at Ironworks Equipment."
		empty.Parent = yardList
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 18
		limit.Parent = empty
	end
end

yardPanel:GetPropertyChangedSignal("Visible"):Connect(refreshYardList)
player:GetAttributeChangedSignal("SaveStatus"):Connect(refreshYardList)
player:GetAttributeChangedSignal("YardWaiting"):Connect(refreshYardList)
do
	local plotName = "Yard_" .. player.UserId
	local function plotChanged(child: Instance)
		if child.Name == plotName then
			refreshYardList()
		end
	end
	Workspace.ChildAdded:Connect(plotChanged)
	Workspace.ChildRemoved:Connect(plotChanged)
end

Remotes.get("YardState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) == "table" and typeof((state :: any).unplaced) == "table" then
		unplaced = (state :: any).unplaced
		refreshYardList()
	end
end)

-- Goal "place your machine": the Yard button breathes until the panel is open.
local yardPulse = Instance.new("UIStroke")
yardPulse.Name = "GoalPulse"
yardPulse.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
yardPulse.Color = Color3.fromRGB(255, 205, 60)
yardPulse.Thickness = 4
yardPulse.Enabled = false
yardPulse.Parent = yardButton
RunService.RenderStepped:Connect(function()
	local index = player:GetAttribute("GoalIndex")
	local def = if typeof(index) == "number" then Objectives[index] else nil
	yardPulse.Enabled = def ~= nil
		and def.id == "place_machine"
		and not yardPanel.Visible
		and not placing
	if yardPulse.Enabled then
		yardPulse.Transparency = if UiKit.reducedMotion()
			then 0.35
			else 0.5 - 0.5 * math.sin(os.clock() * 5)
	end
end)

yardButton.Activated:Connect(function()
	if placing then
		stopPlacing()
		return
	end
	Remotes.get("RequestYard"):FireServer()
	yardPanel.Visible = not yardPanel.Visible
end)

rotateButton.Activated:Connect(rotatePlacing)
cancelButton.Activated:Connect(stopPlacing)

local function placementValid(
	plot: Model,
	p: { cx: number, cz: number, w: number, d: number }
): boolean
	local cells = plot:GetAttribute("Cells")
	local limit = if typeof(cells) == "number" then cells else Yard.CELLS
	if p.cx < 0 or p.cz < 0 or p.cx + p.w > limit or p.cz + p.d > limit then
		return false
	end
	local pieces = plot:FindFirstChild("Pieces")
	if pieces and placing then
		local flat = Machines[placing.machineId].flat == true
		local rect = { cx = p.cx, cz = p.cz, w = p.w, d = p.d, flat = flat }
		for _, model in pieces:GetChildren() do
			local piece = Build.decode(model:GetAttribute("Code"))
			if piece and Build.hitsMachine(piece, rect) then
				return false
			end
		end
	end
	for _, child in plot:GetChildren() do
		local rect = PlacementPreview.machineRect(child)
		if rect and p.cx < rect.cx + rect.w and rect.cx < p.cx + p.w
			and p.cz < rect.cz + rect.d and rect.cz < p.cz + p.d
		then
			return false
		end
	end
	return true
end

local function hidePlacementGhost(part: Part)
	part:SetAttribute("Valid", false)
	part.Transparency = 1
end

updatePlacement = function()
	local p = placing
	if not p or not ghost then
		return
	end
	local plot = myPlot()
	if not plot then
		stopPlacing()
		return
	end
	local camera = Workspace.CurrentCamera
	local origin = plot:GetAttribute("Origin")
	if not camera or typeof(origin) ~= "Vector3" then
		hidePlacementGhost(ghost)
		return
	end
	local mode = UiKit.inputMode()
	local ray
	if mode == "keyboard" then
		local mouse = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	elseif mode == "touch" and touchPoint then
		ray = camera:ScreenPointToRay(touchPoint.X, touchPoint.Y)
	else
		local size = camera.ViewportSize
		ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	end
	confirmButton.Visible = mode == "touch"
	confirmButton.Text = if pendingPlacement then "Placing…" else "Place"
	placeHint.Text = if mode == "touch"
		then "Tap the yard to move it, then press Place"
		elseif mode == "gamepad" then "Aim with the camera  |  A place  |  R1 rotate  |  B cancel"
		else "Click to place  |  R rotate  |  Esc cancel"
	-- Standing outside the yard, the box sits clamped on its edge and is easy to miss: say where to go.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local outside = false
	if root and root:IsA("BasePart") then
		local cells = plot:GetAttribute("Cells")
		local span = (if typeof(cells) == "number" then cells else Yard.CELLS) * Yard.CELL
		local at = root.Position - origin
		outside = at.X < -8 or at.Z < -8 or at.X > span + 8 or at.Z > span + 8
	end
	if pendingPlacement then
		placeHint.Text = "Waiting for placement"
	elseif outside then
		placeHint.Text = "Walk onto your yard first - the green box goes there"
	end
	placeHint.TextColor3 = if outside then Color3.fromRGB(255, 210, 70) else Color3.new(1, 1, 1)
	placeHint.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	placeHint.BackgroundTransparency = if outside then 0.15 else 1
	placeHint.Size = UDim2.new(1, 0, 0, 30)
	placeHint.Position = UDim2.fromOffset(0, -32)
	placeHint.TextWrapped = true
	local hit = PlacementPreview.onPlane(ray, origin.Y + 0.4)
	if not hit then
		hidePlacementGhost(ghost)
		return
	end
	local cellsAttr = plot:GetAttribute("Cells")
	local limit = if typeof(cellsAttr) == "number" then cellsAttr else Yard.CELLS
	local cx = Yard.snapCell(hit.X - origin.X, p.w, limit)
	local cz = Yard.snapCell(hit.Z - origin.Z, p.d, limit)
	if cx == nil or cz == nil then
		hidePlacementGhost(ghost)
		return
	end
	p.cx, p.cz = cx, cz
	local center = Yard.cellCenter(origin, p.cx, p.cz, p.w, p.d)
	ghost.Size = Vector3.new(p.w * Yard.CELL - 0.4, 5, p.d * Yard.CELL - 0.4)
	ghost.Position = center + Vector3.new(0, 2.7, 0)
	ghost.Transparency = 0.5
	local valid = not outside and placementValid(plot, p)
	ghost:SetAttribute("Valid", valid)
	ghost.Color = if valid then Color3.fromRGB(80, 220, 120) else Color3.fromRGB(230, 70, 70)
end
RunService.RenderStepped:Connect(updatePlacement)

UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	local p = placing
	if not p or processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		rotatePlacing()
	elseif input.KeyCode == Enum.KeyCode.Escape then
		stopPlacing()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		confirmPlacing()
	end
end)

-- Touch: a tap moves the ghost; a drag is the camera and moves nothing. Only the Place button confirms.
local touchStarts: { [InputObject]: { at: Vector3, preview: Part } } = {}
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	local preview = ghost
	if preview and input.UserInputType == Enum.UserInputType.Touch and not processed then
		touchStarts[input] = { at = input.Position, preview = preview }
	end
end)
UserInputService.InputEnded:Connect(function(input: InputObject)
	local start = touchStarts[input]
	touchStarts[input] = nil
	if start and start.preview == ghost and (input.Position - start.at).Magnitude < 12 then
		touchPoint = Vector2.new(input.Position.X, input.Position.Y)
	end
end)

-- Contract board panel --------------------------------------------------------------------------
local Materials = require(Config:WaitForChild("Materials"))
local Contracts = require(Config:WaitForChild("Contracts"))

local contractFrame = Instance.new("Frame")
contractFrame.AnchorPoint = Vector2.new(0.5, 0.5)
contractFrame.Position = UDim2.fromScale(0.5, 0.5)
contractFrame.Size = UDim2.fromOffset(420, 330)
contractFrame.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
contractFrame.Visible = false
contractFrame.Parent = gui
panelLook(contractFrame)
local contractCorner = Instance.new("UICorner")
contractCorner.CornerRadius = UDim.new(0, 10)
contractCorner.Parent = contractFrame

local contractTitle = Instance.new("TextLabel")
contractTitle.Size = UDim2.new(1, -60, 0, 44)
contractTitle.Position = UDim2.fromOffset(12, 4)
contractTitle.BackgroundTransparency = 1
contractTitle.TextXAlignment = Enum.TextXAlignment.Left
contractTitle.TextColor3 = Color3.fromRGB(255, 205, 60)
contractTitle.TextScaled = true
contractTitle.Font = Enum.Font.GothamBlack
contractTitle.Text = "Contract Board"
contractTitle.Parent = contractFrame
local contractTitleLimit = Instance.new("UITextSizeConstraint")
contractTitleLimit.MaxTextSize = 24
contractTitleLimit.Parent = contractTitle

local contractClose = Instance.new("TextButton")
contractClose.Size = UDim2.fromOffset(44, 44)
contractClose.Position = UDim2.new(1, -50, 0, 4)
contractClose.BackgroundColor3 = Color3.fromRGB(150, 50, 50)
contractClose.Text = "X"
contractClose.TextColor3 = Color3.new(1, 1, 1)
contractClose.TextScaled = true
contractClose.Font = Enum.Font.GothamBold
contractClose.Parent = contractFrame
do
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 8)
	round.Parent = contractClose
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 22
	limit.Parent = contractClose
end
contractClose.Activated:Connect(function()
	contractFrame.Visible = false
end)

local contractList = Instance.new("ScrollingFrame")
contractList.Position = UDim2.fromOffset(8, 56)
contractList.Size = UDim2.new(1, -16, 1, -64)
contractList.BackgroundTransparency = 1
contractList.BorderSizePixel = 0
contractList.ScrollBarThickness = 6
contractList.Active = true
contractList.ScrollingDirection = Enum.ScrollingDirection.Y
contractList.AutomaticCanvasSize = Enum.AutomaticSize.Y
contractList.CanvasSize = UDim2.new()
contractList.Parent = contractFrame
local contractLayout = Instance.new("UIListLayout")
contractLayout.Padding = UDim.new(0, 8)
contractLayout.SortOrder = Enum.SortOrder.LayoutOrder
contractLayout.Parent = contractList

type ContractRow = {
	id: number,
	materialId: string,
	qty: number,
	reward: number,
	expiresAt: number,
	hands: number,
	truck: number,
	outOfReach: number,
}
type ContractView = {
	frame: Frame,
	button: TextButton,
	refresh: (ContractRow?, boolean?) -> (),
}
local contractViews: { [number]: ContractView } = {}

local function selectedContractOrder(): number?
	for _, view in contractViews do
		if GuiService.SelectedObject == view.button then
			return view.frame.LayoutOrder
		end
	end
	return nil
end

local function restoreContractFocus(order: number?)
	if not order or not contractFrame.Visible or UiKit.inputMode() ~= "gamepad" then
		return
	end
	local selected = GuiService.SelectedObject
	if selected and selected.Selectable and selected:IsDescendantOf(contractFrame) then
		return
	end
	local best, bestIndex, distance = contractClose, math.huge, math.huge
	for _, view in contractViews do
		local nextIndex = view.frame.LayoutOrder
		local gap = math.abs(nextIndex - order)
		if view.button.Selectable and (gap < distance or (gap == distance and nextIndex < bestIndex)) then
			best, bestIndex, distance = view.button, nextIndex, gap
		end
	end
	GuiService.SelectedObject = best
end

local function formatTime(seconds: number): string
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function createContractView(row: ContractRow): ContractView
	local def = Materials[row.materialId]

	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -6, 0, 106)
	frame.BackgroundColor3 = Color3.fromRGB(46, 52, 66)
	frame.Parent = contractList
	local frameCorner = Instance.new("UICorner")
	frameCorner.CornerRadius = UDim.new(0, 8)
	frameCorner.Parent = frame

	-- The request, payout, counted stock and expiry stay visible at a glance.
	local function line(y: number, height: number, size: number, font: Enum.Font): TextLabel
		local label = Instance.new("TextLabel")
		label.Position = UDim2.fromOffset(10, y)
		label.Size = UDim2.new(1, -20, 0, height)
		label.BackgroundTransparency = 1
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Font = font
		label.Parent = frame
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = size
		limit.Parent = label
		return label
	end
	local request = line(8, 22, 17, Enum.Font.GothamBold)
	request.Size = UDim2.new(1, -108, 0, 22)
	request.Text = string.format("%d × %s", row.qty, if def then def.displayName else row.materialId)
	local pay = line(8, 22, 17, Enum.Font.GothamBlack)
	pay.Position = UDim2.new(1, -94, 0, 8)
	pay.Size = UDim2.fromOffset(84, 22)
	pay.TextXAlignment = Enum.TextXAlignment.Right
	pay.TextColor3 = Color3.fromRGB(255, 205, 60)
	pay.Text = formatMoney(row.reward)
	local stock = line(33, 19, 14, Enum.Font.Gotham)
	local timer = line(62, 18, 13, Enum.Font.Gotham)
	timer.Size = UDim2.new(1, -138, 0, 18)
	local track = Instance.new("Frame")
	track.Position = UDim2.fromOffset(10, 86)
	track.Size = UDim2.new(1, -138, 0, 3)
	track.BackgroundColor3 = Color3.fromRGB(32, 38, 50)
	track.BorderSizePixel = 0
	track.Parent = frame
	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.Parent = track
	local deliver = Instance.new("TextButton")
	deliver.Size = UDim2.fromOffset(110, 44)
	deliver.Position = UDim2.new(1, -118, 0, 54)
	deliver.TextWrapped = true
	deliver.TextColor3 = Color3.new(1, 1, 1)
	deliver.TextScaled = true
	deliver.Font = Enum.Font.GothamBold
	deliver.Name = "Deliver" .. row.id
	deliver.Parent = frame
	local deliverRound = Instance.new("UICorner")
	deliverRound.CornerRadius = UDim.new(0, 8)
	deliverRound.Parent = deliver
	local deliverLimit = Instance.new("UITextSizeConstraint")
	deliverLimit.MaxTextSize = 20
	deliverLimit.Parent = deliver
	local canDeliver, canRoute, atBoard = false, false, false
	local busyUntil = 0
	local function refresh(updated: ContractRow?, nearBoard: boolean?)
		if updated then
			row = updated
			atBoard = nearBoard == true
		end
		local available = row.hands + row.truck
		local need = math.max(0, row.qty - available)
		local left = Contracts.secondsRemaining(row.expiresAt, Workspace:GetServerTimeNow())
		canDeliver = atBoard and left > 0 and need == 0
		canRoute = not atBoard and left > 0
		local waiting = canDeliver and os.clock() < busyUntil
		stock.Text = if row.outOfReach > 0
			then string.format("Bag %d  /  Truck away (%d)", row.hands, row.outOfReach)
			else string.format("Bag %d  +  Truck %d", row.hands, row.truck)
		fill.Size = UDim2.fromScale(math.clamp(available / row.qty, 0, 1), 1)
		fill.BackgroundColor3 = if need == 0 then Color3.fromRGB(90, 190, 120) else Color3.fromRGB(245, 195, 60)
		timer.Text = if left <= 0 then "Expired" else formatTime(left) .. " left"
		timer.TextColor3 = if left <= 0
			then Color3.fromRGB(220, 110, 110)
			elseif left < 60 then Color3.fromRGB(240, 170, 90)
			else Color3.fromRGB(170, 175, 190)
		deliver.Text = if left <= 0
			then "Expired"
			elseif canRoute then "Track board"
			elseif waiting then "Sending..."
			elseif canDeliver then "Deliver"
			elseif row.outOfReach >= need then "Park truck nearby"
			else string.format("Need %d", need)
		deliver.BackgroundColor3 = if canDeliver
			then Color3.fromRGB(50, 140, 80)
			elseif canRoute then Color3.fromRGB(65, 89, 124)
			else Color3.fromRGB(85, 85, 90)
		deliver.Selectable = canDeliver or canRoute
		deliver.AutoButtonColor = (canDeliver and not waiting) or canRoute
	end
	deliver.Activated:Connect(function()
		refresh()
		if canDeliver and os.clock() >= busyUntil then
			busyUntil = os.clock() + 1.25
			refresh()
			Remotes.get("DeliverContract"):FireServer(row.id)
		elseif canRoute then
			Remotes.get("RecapWaypoint"):FireServer("ContractBoard")
			contractFrame.Visible = false
		end
	end)
	return { frame = frame, button = deliver, refresh = refresh }
end

local function renderContracts(rows: { ContractRow }, atBoard: boolean)
	local selectedOrder = selectedContractOrder()
	local nextViews: { [number]: ContractView } = {}
	for order, row in rows do
		local view = contractViews[row.id] or createContractView(row)
		view.frame.LayoutOrder = order
		view.refresh(row, atBoard)
		nextViews[row.id] = view
	end
	for id, view in contractViews do
		if not nextViews[id] then
			view.frame:Destroy()
		end
	end
	contractViews = nextViews
	restoreContractFocus(selectedOrder)
end

Remotes.get("ContractState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		return
	end
	local s = state :: any
	if typeof(s.contracts) ~= "table" then
		return
	end
	if s.open == true then
		contractFrame.Visible = true
	end
	if contractFrame.Visible then
		renderContracts(s.contracts, s.atBoard == true)
	end
end)

-- Keep the countdown fresh between server stock updates.
task.spawn(function()
	while true do
		task.wait(1)
		if contractFrame.Visible then
			local selectedOrder = selectedContractOrder()
			for _, view in contractViews do
				view.refresh(nil, nil)
			end
			restoreContractFocus(selectedOrder)
		end
	end
end)

-- Salvage Codex panel -----------------------------------------------------------------------------
local CodexConfig = require(Config:WaitForChild("Codex"))
local SalvageObjectsConfig = require(Config:WaitForChild("SalvageObjects"))

local codexButton = Instance.new("TextButton")
codexButton.Name = "CodexButton"
codexButton.AnchorPoint = Vector2.new(0, 1)
codexButton.Position = UDim2.new(0, 130, 1, -10)
codexButton.Size = UDim2.fromOffset(110, 48)
codexButton.BackgroundColor3 = Color3.fromRGB(100, 80, 140)
codexButton.Text = "Codex"
codexButton.TextColor3 = Color3.new(1, 1, 1)
codexButton.TextScaled = true
codexButton.Font = Enum.Font.GothamBold
codexButton.Parent = gui
Instance.new("UICorner").Parent = codexButton

local codexFrame = Instance.new("Frame")
codexFrame.Name = "CodexPanel"
codexFrame.AnchorPoint = Vector2.new(0, 1)
codexFrame.Position = UDim2.new(0, 130, 1, -64)
codexFrame.Size = UDim2.fromOffset(380, 330)
codexFrame.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
codexFrame.Visible = false
codexFrame.Parent = gui
panelLook(codexFrame)
Instance.new("UICorner").Parent = codexFrame

local codexScroll = Instance.new("ScrollingFrame")
codexScroll.Position = UDim2.fromOffset(8, 104)
codexScroll.Size = UDim2.new(1, -16, 1, -150) -- the flavor line sits below the grid
codexScroll.BackgroundTransparency = 1
codexScroll.ScrollBarThickness = 6
codexScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
codexScroll.CanvasSize = UDim2.new()
codexScroll.Parent = codexFrame
local codexLayout = Instance.new("UIListLayout")
codexLayout.Padding = UDim.new(0, 6)
codexLayout.SortOrder = Enum.SortOrder.LayoutOrder
codexLayout.Parent = codexScroll

-- Tabs: one per group plus "All", so a long Codex is read a page at a time. renderCodex skips the groups the tab hides.
local codexTab = "all"
-- Short labels keep the horizontal tab strip compact.
local CODEX_TAB_NAMES: { [string]: string } = {
	common = "Mats",
	salvage = "Finds",
	rare = "Rare",
	mutations = "Muts",
	conditional = "Cond.",
	secrets = "Secret",
	places = "Places",
}
local codexTabRow = Instance.new("ScrollingFrame")
codexTabRow.Name = "CodexTabs"
codexTabRow.Position = UDim2.fromOffset(8, 52)
codexTabRow.Size = UDim2.new(1, -16, 0, 49)
codexTabRow.BackgroundTransparency = 1
codexTabRow.AutomaticCanvasSize = Enum.AutomaticSize.X
codexTabRow.CanvasSize = UDim2.new()
codexTabRow.ScrollingDirection = Enum.ScrollingDirection.X
codexTabRow.ScrollBarThickness = 4
codexTabRow.Selectable = false
codexTabRow.Parent = codexFrame
local codexTabLayout = Instance.new("UIListLayout")
codexTabLayout.FillDirection = Enum.FillDirection.Horizontal
codexTabLayout.Padding = UDim.new(0, 4)
codexTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
codexTabLayout.Parent = codexTabRow
local codexTabButtons: { [string]: TextButton } = {}
local renderCodex: () -> () = function() end
do
	local tabs = { { key = "all", label = "All" } }
	for _, group in CodexConfig.GROUPS do
		table.insert(tabs, { key = group.key, label = CODEX_TAB_NAMES[group.key] or group.title })
	end
	for order, tab in tabs do
		local b = Instance.new("TextButton")
		b.Name = "Tab_" .. tab.key
		b.LayoutOrder = order
		b.Size = UDim2.fromOffset(58, 44)
		b.BackgroundColor3 = Color3.fromRGB(55, 55, 62)
		b.TextColor3 = Color3.new(1, 1, 1)
		b.TextScaled = true
		b.Font = Enum.Font.GothamBold
		b.Text = tab.label
		b.Parent = codexTabRow
		Instance.new("UICorner").Parent = b
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 14
		limit.Parent = b
		codexTabButtons[tab.key] = b
		b.Activated:Connect(function()
			codexTab = tab.key
			renderCodex()
		end)
	end
end
do
	-- Tapping a found tile shows its one line of flavor here (renderCodex looks this label up by name).
	local flavorLine = Instance.new("TextLabel")
	flavorLine.Name = "FlavorLine"
	flavorLine.AnchorPoint = Vector2.new(0, 1)
	flavorLine.Position = UDim2.new(0, 10, 1, -6)
	flavorLine.Size = UDim2.new(1, -20, 0, 40)
	flavorLine.BackgroundTransparency = 1
	flavorLine.TextWrapped = true
	flavorLine.TextScaled = true
	flavorLine.TextXAlignment = Enum.TextXAlignment.Left
	flavorLine.Font = Enum.Font.GothamMedium
	flavorLine.TextColor3 = Color3.fromRGB(170, 175, 185)
	flavorLine.Text = "Tap a find to read about it."
	flavorLine.Parent = codexFrame
	local flavorLimit = Instance.new("UITextSizeConstraint")
	flavorLimit.MaxTextSize = 15
	flavorLimit.Parent = flavorLine
end

local MutationsConfig = require(Config:WaitForChild("Mutations"))
local codexState: { found: { [string]: boolean }, paid: { [string]: boolean } } =
	{ found = {}, paid = {} }

local function codexName(id: string): string
	local m = Materials[id]
	if m then
		return m.displayName
	end
	local s = SalvageObjectsConfig[id]
	if s then
		return s.displayName
	end
	local mut = MutationsConfig.byId(id)
	if mut then
		return mut.displayName
	end
	return CodexConfig.EXTRA_NAMES[id] or id
end

renderCodex = function()
	for key, b in codexTabButtons do
		b.BackgroundColor3 = if key == codexTab
			then Color3.fromRGB(110, 90, 160)
			else Color3.fromRGB(55, 55, 62)
	end
	for _, child in codexScroll:GetChildren() do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	for order, group in CodexConfig.GROUPS do
		if codexTab ~= "all" and group.key ~= codexTab then
			continue
		end
		local have = 0
		for _, id in group.ids do
			if codexState.found[id] then
				have += 1
			end
		end
		local header = Instance.new("TextLabel")
		header.LayoutOrder = order * 2 - 1
		header.Size = UDim2.new(1, -8, 0, 26)
		header.BackgroundTransparency = 1
		header.TextXAlignment = Enum.TextXAlignment.Left
		header.TextColor3 = Color3.fromRGB(255, 205, 60)
		header.Font = Enum.Font.GothamBold
		header.TextScaled = true
		header.Text = string.format(
			"%s  %d/%d  %s",
			group.title,
			have,
			#group.ids,
			if codexState.paid[group.key]
				then "(complete, paid)"
				else "(+$" .. group.milestone .. " when complete)"
		)
		header.Parent = codexScroll

		local grid = Instance.new("Frame")
		grid.LayoutOrder = order * 2
		grid.BackgroundTransparency = 1
		grid.Size = UDim2.new(1, -8, 0, math.ceil(#group.ids / 3) * 52)
		grid.Parent = codexScroll
		local cells = Instance.new("UIGridLayout")
		cells.CellSize = UDim2.new(0.333, -6, 0, 46)
		cells.CellPadding = UDim2.fromOffset(6, 6)
		cells.Parent = grid
		for _, id in group.ids do
			local found = codexState.found[id] == true
			local tile = Instance.new("TextButton")
			tile.AutoButtonColor = false
			tile.Name = "Tile_" .. id
			tile.BackgroundColor3 = if found
				then Color3.fromRGB(60, 120, 80)
				else Color3.fromRGB(55, 55, 62)
			tile.TextColor3 = if found then Color3.new(1, 1, 1) else Color3.fromRGB(130, 130, 140)
			tile.TextScaled = true
			tile.Font = Enum.Font.GothamMedium
			local hint = CodexConfig.CONDITIONS[id]
			tile.Text = if found then codexName(id) elseif hint then "??? " .. hint else "???"
			tile.Parent = grid
			tile.Activated:Connect(function()
				local line = codexFrame:FindFirstChild("FlavorLine") :: TextLabel?
				if line then
					line.Text = if found
						then (CodexConfig.FLAVOR[id] or codexName(id))
						elseif hint then "Not found yet. " .. hint
						else "Not found yet."
				end
			end)
			Instance.new("UICorner").Parent = tile
			local limit = Instance.new("UITextSizeConstraint")
			limit.MaxTextSize = 15
			limit.Parent = tile
		end
	end
end

Remotes.get("CodexState").OnClientEvent:Connect(function(state: unknown)
	if typeof(state) ~= "table" then
		return
	end
	local s = state :: any
	if typeof(s.found) == "table" and typeof(s.paid) == "table" then
		codexState = { found = s.found, paid = s.paid }
		if codexFrame.Visible then
			renderCodex()
		end
	end
end)

codexButton.Activated:Connect(function()
	codexFrame.Visible = not codexFrame.Visible
	if codexFrame.Visible then
		renderCodex()
		Remotes.get("RequestCodex"):FireServer()
	end
end)

-- Dismantle juice: a ding that rises each step, a particle pop, a step toast and a loot tally -------
do
	local Audio = require(Config:WaitForChild("Audio"))
	local SoundEffects = require(script:WaitForChild("SoundEffects"))
	local Debris = game:GetService("Debris")

	local stepLabel = Instance.new("TextLabel")
	stepLabel.Name = "StepToast"
	stepLabel.AnchorPoint = Vector2.new(0.5, 0.5)
	stepLabel.Position = UDim2.fromScale(0.5, 0.66)
	stepLabel.Size = UDim2.new(0.86, 0, 0, 52)
	stepLabel.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	stepLabel.BackgroundTransparency = 0.25
	stepLabel.TextColor3 = Color3.fromRGB(255, 235, 150)
	stepLabel.TextScaled = true
	stepLabel.TextWrapped = true
	stepLabel.Font = Enum.Font.GothamBold
	stepLabel.Visible = false
	stepLabel.Parent = gui
	Instance.new("UICorner").Parent = stepLabel
	do
		local bounds = Instance.new("UISizeConstraint")
		bounds.MaxSize = Vector2.new(520, 52)
		bounds.Parent = stepLabel
		local textBounds = Instance.new("UITextSizeConstraint")
		textBounds.MinTextSize = 12
		textBounds.MaxTextSize = 20
		textBounds.Parent = stepLabel
	end
	local stepToken = 0
	local clearPromptProgress: (() -> ())? = nil

	local function clearProgress()
		if clearPromptProgress then
			clearPromptProgress()
		end
	end

	local function showPromptProgress(object: unknown, stage: number, total: number): boolean
		if typeof(object) ~= "Instance" or not object:IsA("Model") then
			return false
		end
		local primary = object.PrimaryPart
		local prompt = primary and primary:FindFirstChild("ProximityPrompt")
		if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled or prompt.ActionText ~= "Dismantle" then
			return false
		end
		local original = prompt.ObjectText
		local progress = string.format("%s  %d/%d", original, stage, total)
		prompt.ObjectText = progress
		local stageChanged = object:GetAttributeChangedSignal("Stage"):Connect(function()
			if object:GetAttribute("Stage") ~= stage then
				clearProgress()
			end
		end)
		local removed = prompt.Destroying:Once(clearProgress)
		clearPromptProgress = function()
			clearPromptProgress = nil
			stageChanged:Disconnect()
			removed:Disconnect()
			if prompt.Parent and prompt.ObjectText == progress then
				prompt.ObjectText = original
			end
		end
		return true
	end

	UserInputService.LastInputTypeChanged:Connect(function()
		if UiKit.inputMode() ~= "touch" then
			clearProgress()
		end
	end)

	local function playDing(step: number, total: number, final: boolean)
		-- Pitch climbs with progress; the last step jumps higher as a stinger.
		local pitch = 0.9 + 0.5 * (step / math.max(total, 1)) + (if final then 0.3 else 0)
		SoundEffects.play(Audio.IDS.salvageStep, 0.6, pitch)
	end

	local function popAt(position: Vector3, big: boolean)
		local anchor = Instance.new("Part")
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.CanTouch = false
		anchor.Transparency = 1
		anchor.Size = Vector3.one
		anchor.Position = position
		local emitter = Instance.new("ParticleEmitter")
		emitter.Rate = 0
		emitter.Lifetime = NumberRange.new(0.4, 0.8)
		emitter.Speed = NumberRange.new(12, 22)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.5, 0)
		emitter.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 120, 50))
		emitter.LightEmission = 0.6
		emitter.Parent = anchor
		anchor.Parent = Workspace
		emitter:Emit(if big then 40 else 14)
		Debris:AddItem(anchor, 1.5)
	end

	Remotes.get("DismantleStep").OnClientEvent:Connect(function(payload: unknown)
		if typeof(payload) ~= "table" then
			return
		end
		local p = payload :: any
		if typeof(p.stage) ~= "number" or typeof(p.total) ~= "number" then
			return
		end
		local final = typeof(p.loot) == "table"
		playDing(p.stage, p.total, final)
		if
			player:GetAttribute("Setting_lowGraphics") ~= true
			and not UiKit.reducedMotion()
			and typeof(p.object) == "Instance"
			and p.object:IsA("Model")
		then
			popAt(p.object:GetPivot().Position + Vector3.new(0, 2, 0), final)
		end
		local touch = UiKit.inputMode() == "touch"
		clearProgress()
		if touch and not final and showPromptProgress(p.object, p.stage, p.total) then
			stepLabel.Visible = false
			return
		end

		local text = string.format("Step %d of %d. Hold again.", p.stage, p.total)
		if final then
			local parts = {}
			for materialId, qty in p.loot do
				local def = Materials[materialId]
				table.insert(
					parts,
					string.format("+%d %s", qty, if def then def.displayName else materialId)
				)
			end
			table.sort(parts)
			local destinations = {}
			if p.truck == true then
				table.insert(destinations, "pickup bed")
			end
			if p.backpack == true then
				table.insert(destinations, "backpack")
			end
			if p.spill == true then
				table.insert(destinations, "pile nearby")
			end
			if p.looseParts == true then
				table.insert(destinations, "loose parts nearby")
			end
			local summary = if #destinations > 0 then "Salvage · " .. table.concat(destinations, " + ")
				elseif #parts > 0 then table.concat(parts, ", ")
				else "Dismantled."
			if touch then
				local notifications = playerGui:FindFirstChild("Notifications")
				local localToast = notifications and notifications:FindFirstChild("PostLocalToast")
				if localToast and localToast:IsA("BindableEvent") then
					stepLabel.Visible = false
					localToast:Fire(summary)
					return
				end
			end
			text = if #parts > 0 and #destinations > 0 then table.concat(parts, ", ") .. "\n" .. summary else summary
		end
		stepToken += 1
		local mine = stepToken
		stepLabel.Text = text
		stepLabel.Visible = true
		task.delay(if final then 3 else 2.5, function()
			if stepToken == mine then
				stepLabel.Visible = false
			end
		end)
	end)
end

-- Weather visuals: screen dimming and rain particles above the camera (cosmetic only) ---------------
local WeatherConfig = require(Config:WaitForChild("Weather"))
local Lighting = game:GetService("Lighting")

local weatherDim = Instance.new("ColorCorrectionEffect")
weatherDim.Name = "WeatherDim"
weatherDim.Brightness = 0
weatherDim.Parent = Lighting

local rainPart = Instance.new("Part")
rainPart.Name = "RainEmitterPart"
rainPart.Anchored = true
rainPart.CanCollide = false
rainPart.CanQuery = false
rainPart.CanTouch = false
rainPart.Transparency = 1
rainPart.Size = Vector3.new(60, 1, 60)
local rain = Instance.new("ParticleEmitter")
rain.Name = "Rain"
rain.Rate = 0
rain.Lifetime = NumberRange.new(1.2, 1.6)
rain.Speed = NumberRange.new(70, 90)
rain.EmissionDirection = Enum.NormalId.Bottom
rain.Size = NumberSequence.new(0.12)
rain.Transparency = NumberSequence.new(0.35)
rain.Color = ColorSequence.new(Color3.fromRGB(170, 190, 230))
rain.Orientation = Enum.ParticleOrientation.VelocityParallel
rain.Parent = rainPart
rainPart.Parent = Workspace

local function updateWeather()
	local state = WeatherConfig.STATES[tostring(Workspace:GetAttribute("Weather"))]
	local lowGraphics = player:GetAttribute("Setting_lowGraphics") == true
	rain.Rate = if state and not lowGraphics then state.rain else 0
	weatherDim.Brightness = -(if state then state.dim else 0)
	if lowGraphics then
		rain:Clear()
	end
end
Workspace:GetAttributeChangedSignal("Weather"):Connect(updateWeather)
player:GetAttributeChangedSignal("Setting_lowGraphics"):Connect(updateWeather)
updateWeather()

RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	if camera and rain.Rate > 0 then
		rainPart.Position = camera.CFrame.Position + Vector3.new(0, 35, 0)
	end
end)

-- Paint picker (garage cosmetics) -------------------------------------------------------------
local PaintConfig = require(Config:WaitForChild("Paint"))

local paintButton = Instance.new("TextButton")
paintButton.Name = "PaintButton"
paintButton.AnchorPoint = Vector2.new(0, 1)
paintButton.Position = UDim2.new(0, 250, 1, -10)
paintButton.Size = UDim2.fromOffset(110, 48)
paintButton.BackgroundColor3 = Color3.fromRGB(150, 90, 50)
paintButton.Text = "Paint"
paintButton.TextColor3 = Color3.new(1, 1, 1)
paintButton.TextScaled = true
paintButton.Font = Enum.Font.GothamBold
paintButton.Parent = gui
Instance.new("UICorner").Parent = paintButton

local paintFrame = Instance.new("Frame")
paintFrame.Name = "PaintPanel"
paintFrame.AnchorPoint = Vector2.new(0, 1)
paintFrame.Position = UDim2.new(0, 250, 1, -64)
paintFrame.Size = UDim2.fromOffset(408, 258)
paintFrame.BackgroundColor3 = Color3.fromRGB(32, 34, 40)
paintFrame.Visible = false
paintFrame.Parent = gui
panelLook(paintFrame)
Instance.new("UICorner").Parent = paintFrame
local paintTitle = Instance.new("TextLabel")
paintTitle.Size = UDim2.new(1, -68, 0, 44)
paintTitle.Position = UDim2.fromOffset(12, 4)
paintTitle.BackgroundTransparency = 1
paintTitle.TextColor3 = Color3.fromRGB(255, 205, 60)
paintTitle.Font = Enum.Font.GothamBold
paintTitle.TextScaled = true
paintTitle.TextXAlignment = Enum.TextXAlignment.Left
paintTitle.Text = "Truck paint (applies live)"
paintTitle.Parent = paintFrame
do
	local palette = Instance.new("ScrollingFrame")
	palette.Name = "PaintPalette"
	palette.Position = UDim2.fromOffset(8, 54)
	palette.Size = UDim2.new(1, -16, 1, -62)
	palette.BackgroundTransparency = 1
	palette.AutomaticCanvasSize = Enum.AutomaticSize.Y
	palette.CanvasSize = UDim2.new()
	palette.ScrollingDirection = Enum.ScrollingDirection.Y
	palette.ScrollBarThickness = 5
	palette.Selectable = false
	palette.Parent = paintFrame
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.25, -8, 0, 44)
	grid.CellPadding = UDim2.fromOffset(6, 6)
	grid.FillDirectionMaxCells = 4
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = palette
	for i, entry in PaintConfig.COLORS do
		local swatch = Instance.new("TextButton")
		swatch.Name = "Swatch" .. i
		swatch.LayoutOrder = i
		swatch.BackgroundColor3 = entry.color
		swatch.Text = if entry.requiresEntries
			then "Codex " .. entry.requiresEntries
			elseif entry.requiresDiscovery == "rush_orange" then "Rush"
			elseif entry.requiresDiscovery then "???"
			elseif entry.requiresItem then "Crate"
			else ""
		swatch.TextScaled = true
		swatch.Parent = palette
		Instance.new("UICorner").Parent = swatch
		swatch.Activated:Connect(function()
			Remotes.get("SetPaint"):FireServer(i)
		end)
		if entry.requiresItem then -- crate colours show only while rolls are on
			local function show()
				swatch.Visible = ReplicatedStorage:GetAttribute("RollsActive") == true
			end
			ReplicatedStorage:GetAttributeChangedSignal("RollsActive"):Connect(show)
			show()
		end
	end
end
paintButton.Activated:Connect(function()
	paintFrame.Visible = not paintFrame.Visible
end)

-- Phone and controller pass for the panels built in this file (planner Q29). In its own block to save registers.
do
	UiKit.fit(shopFrame, 680, 470)
	UiKit.fit(contractFrame, 480, 380)
	UiKit.fit(codexFrame, 460, 380)
	UiKit.fit(paintFrame, 420, 280)
	UiKit.fit(yardPanel, 380, 320)
	UiKit.addCloseButton(codexFrame)
	UiKit.addCloseButton(paintFrame)
	UiKit.addCloseButton(yardPanel)
	do
		local codexTitle = Instance.new("TextLabel")
		codexTitle.Position = UDim2.fromOffset(12, 4)
		codexTitle.Size = UDim2.new(1, -68, 0, 44)
		codexTitle.BackgroundTransparency = 1
		codexTitle.Font = Enum.Font.GothamBold
		codexTitle.TextSize = 18
		codexTitle.TextXAlignment = Enum.TextXAlignment.Left
		codexTitle.TextColor3 = Color3.new(1, 1, 1)
		codexTitle.Text = "Salvage Codex"
		codexTitle.Parent = codexFrame
	end

	local function firstButton(frame: GuiObject): GuiObject?
		-- Prefer an action button over the red close button.
		local close: GuiObject? = nil
		local first: GuiObject? = nil
		local firstOrder = math.huge
		for _, d in frame:GetDescendants() do
			if d:IsA("TextButton") and d.Visible and d.Selectable then
				if d.Text == "X" then
					close = d
				else
					-- Shop rows are sorted by LayoutOrder, not by creation: take the top one on screen.
					local order = if d.Parent and d.Parent:IsA("GuiObject")
						then d.Parent.LayoutOrder
						else 0
					if order < firstOrder then
						first = d
						firstOrder = order
					end
				end
			end
		end
		return first or close
	end

	local panels: { GuiObject } = { shopFrame, contractFrame, codexFrame, yardPanel, paintFrame }
	for _, panel in panels do
		UiKit.enforce(panel)
		-- A controller must land on a button, never on the list box behind it.
		for _, d in panel:GetDescendants() do
			if d:IsA("ScrollingFrame") then
				d.Selectable = false
			end
		end
		UiKit.focusOnOpen(panel, function()
			return firstButton(panel)
		end)
		UiKit.closeOnB(panel)
	end

	-- The shop, contract and yard lists are rebuilt while open; keep a controller from losing its selection.
	for _, panel in { shopFrame :: GuiObject, contractFrame :: GuiObject, yardPanel :: GuiObject } do
		panel.DescendantAdded:Connect(function()
			task.defer(function()
				if
					panel.Visible
					and string.sub(UserInputService:GetLastInputType().Name, 1, 7) == "Gamepad"
					and not (
						GuiService.SelectedObject
						and GuiService.SelectedObject:IsDescendantOf(panel)
					)
				then
					GuiService.SelectedObject = firstButton(panel)
				end
			end)
		end)
	end

	-- Share the phone minimap width with the objective banner so both fit on a short screen.
	local MinimapLayout = require(Config:WaitForChild("Minimap"))
	local function layoutBottom(viewport: Vector2)
		local touch = UserInputService.TouchEnabled
		local narrow = touch or viewport.X < 760
		local safe = gui.AbsoluteSize
		local width = if safe.X > 0 then safe.X else viewport.X
		local height = if safe.Y > 0 then safe.Y else viewport.Y
		local goalTop, goalHeight, cargoInset = DriveHudLayout.phoneHud(height)
		local hudWidth = DriveHudLayout.cargoWidth(width)
		hud.Size = if narrow then UDim2.fromOffset(hudWidth, math.max(DriveHudLayout.CARGO_HEIGHT, 44))
			else UDim2.fromOffset(580, 48)
		hud.Position = UDim2.new(0.5, 0, 1, if touch then -cargoInset elseif narrow then -64 else -10)
		placeBar.Position = UDim2.new(0.5, 0, 1, if touch then -cargoInset - 46 elseif narrow then -112 else -62)
		objective.TextScaled = not touch
		local mapWidth = if touch then MinimapLayout.diameter(viewport.X, viewport.Y, true) else 0
		objective.Size = if touch then UDim2.new(1, -mapWidth - 38, 0, goalHeight) else UDim2.new(0.6, 0, 0, 30)
		if touch then
			objective.AnchorPoint = Vector2.zero
			objective.Position = UDim2.fromOffset(12, goalTop)
		elseif viewport.X >= 1100 then
			objective.AnchorPoint = Vector2.new(0.5, 1)
			objective.Position = UDim2.new(0.5, 0, 1, if narrow then -104 else -56)
		else
			objective.AnchorPoint = Vector2.new(0.5, 0)
			objective.Position = UDim2.new(0.5, 0, 0, 62)
		end
		objective.TextSize = 14
		objective.TextWrapped = true
		objective.TextTruncate = Enum.TextTruncate.AtEnd
	end
	UiKit.watchViewport(layoutBottom)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local camera = Workspace.CurrentCamera
		if camera then
			layoutBottom(camera.ViewportSize)
		end
	end)
end

-- One panel at a time: they share the same corner of the screen and used to stack on each other.
do
	local all: { GuiObject } = { shopFrame, contractFrame, codexFrame, yardPanel, paintFrame }
	for _, opened in all do
		opened:GetPropertyChangedSignal("Visible"):Connect(function()
			if opened.Visible then
				for _, other in all do
					if other ~= opened then
						other.Visible = false
					end
				end
			end
		end)
	end
end

print("[MotorTycoon] client started")
