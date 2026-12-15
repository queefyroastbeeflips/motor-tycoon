--!strict
-- Where the goal marker should point (flag guide). Pure choice of a place for the current objective; GuideService
-- finds it in the world and the client only draws it.

local Guide = {}

-- Carrying at least this share of the limit while saving up: go and sell before gathering more.
Guide.FULL_SHARE = 0.5

local FIXED: { [string]: string } = {
	sell = "LocalScrapDealer",
	sell_load = "LocalScrapDealer",
	place_machine = "Yard",
	get_pickup = "StarterGarage",
	haul = "Wreck",
	buy_trailer = "CountyTrailerSales",
	buy_press = "IronworksEquipment",
	buy_big_truck = "WestfieldMotors",
	first_contract = "ContractBoard",
	buy_tool = "MillersHardware",
}

Guide.NAMES = {
	Crate = "Crate",
	Wreck = "Car wreck",
	Yard = "Your yard",
	Machine = "Your machine",
	LocalScrapDealer = "Scrap dealer",
	StarterGarage = "Starter Garage",
	IronworksEquipment = "Ironworks",
	CountyTrailerSales = "Trailer sales",
	WestfieldMotors = "Westfield Motors",
	MillersHardware = "Miller's Hardware",
	ContractBoard = "Contract Board",
} :: { [string]: string }

-- Scrap needed before the "process" goal can be done at the yard.
Guide.SCRAP_NEEDED = 10

-- nil means no marker: the goal has no single place.
-- machinePrice is the price of the first machine; carry and limit are the carried weight and its cap.
function Guide.pick(
	goal: string?,
	money: number,
	machinePrice: number,
	carry: number,
	limit: number,
	scrap: number,
	upgradeShop: string?, -- goal "upgrade": the shop selling the next rung
	upgradePrice: number?,
	upgradeLocked: boolean? -- the tier is not reached yet
): string?
	if goal == nil then
		return nil
	end
	if goal == "salvage" or goal == "strip_more" or goal == "use_torch" then
		return "Crate"
	end
	if goal == "buy_machine" then
		if money >= machinePrice then
			return "IronworksEquipment"
		end
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	-- Tier 1 is reached by selling: gather until there is a load worth taking to the dealer.
	if goal == "reach_tier1" then
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	-- The upgrade ladder: go and shop when ready, otherwise earn the money the same way as for the tier goal.
	if goal == "upgrade" then
		if upgradeShop and not upgradeLocked and money >= (upgradePrice or math.huge) then
			return upgradeShop
		end
		return if limit > 0 and carry >= limit * Guide.FULL_SHARE
			then "LocalScrapDealer"
			else "Crate"
	end
	if goal == "process" then
		return if scrap >= Guide.SCRAP_NEEDED then "Machine" else "Crate"
	end
	return FIXED[goal]
end

export type TutorialStep = {
	id: string,
	title: string,
	body: string,
	goals: { string },
	place: string,
}

-- First-run step overlay text (drive, tow, sell, upgrade): wired to Guide.client.luau.
Guide.STEPS = {
	{
		id = "drive",
		title = "1. Drive Your Truck",
		body = "Claim your free truck at the Starter Garage and drive toward a glowing Crate or Wreck marker.",
		goals = { "salvage", "strip_more", "get_pickup" },
		place = "StarterGarage",
	},
	{
		id = "tow",
		title = "2. Tow & Haul Wrecks",
		body = "Back up to a Car Wreck and use Tow / Winch (or fill your bed) to haul heavy salvage.",
		goals = { "haul" },
		place = "Wreck",
	},
	{
		id = "sell",
		title = "3. Sell at the Dealer",
		body = "Follow the Scrap Dealer arrow and park on the pad to cash in your load and unlock Tier 1.",
		goals = { "sell", "sell_load", "reach_tier1", "first_contract" },
		place = "LocalScrapDealer",
	},
	{
		id = "upgrade",
		title = "4. Upgrade & Expand",
		body = "Spend cash on cutting tools, yard machines, and new truck parts at the Shops and Garage.",
		goals = {
			"buy_tool",
			"use_torch",
			"buy_machine",
			"place_machine",
			"process",
			"buy_trailer",
			"buy_press",
			"buy_big_truck",
			"upgrade",
		},
		place = "IronworksEquipment",
	},
} :: { TutorialStep }

local STEP_BY_PLACE: { [string]: number } = {
	Crate = 1,
	StarterGarage = 1,
	Wreck = 2,
	LocalScrapDealer = 3,
	ContractBoard = 3,
	Yard = 4,
	Machine = 4,
	IronworksEquipment = 4,
	MillersHardware = 4,
	WestfieldMotors = 4,
	CountyTrailerSales = 4,
}

-- Matches either an active Objective id or GuideName attribute to one of the 4 tutorial steps.
function Guide.stepForGoal(goalId: string?, guideName: string?): number?
	if typeof(goalId) == "string" and goalId ~= "" then
		for index, step in Guide.STEPS do
			for _, id in step.goals do
				if id == goalId then
					return index
				end
			end
		end
	end
	if typeof(guideName) == "string" and guideName ~= "" then
		local direct = STEP_BY_PLACE[guideName]
		if direct then
			return direct
		end
		for place, displayName in Guide.NAMES do
			if displayName == guideName and STEP_BY_PLACE[place] then
				return STEP_BY_PLACE[place]
			end
		end
	end
	return nil
end

export type SessionCard = {
	id: string,
	timeLabel: string,
	minSeconds: number,
	maxSeconds: number,
	title: string,
	body: string,
	goals: { string },
	place: string,
}

-- First 15 minutes onboarding cards synced to docs/GAME_BIBLE.md section 4 (client-only visuals, skippable).
Guide.FIRST_15_WINDOW_SECONDS = 900
Guide.FIRST_15_CARDS = {
	{
		id = "first_strip",
		timeLabel = "0:00",
		minSeconds = 0,
		maxSeconds = 45,
		title = "First Strip",
		body = "Hold E on a crate nearby (2 holds) for quick sparks and your first scrap.",
		goals = { "salvage", "strip_more" },
		place = "Crate",
	},
	{
		id = "fill_carry",
		timeLabel = "0:45",
		minSeconds = 45,
		maxSeconds = 90,
		title = "Fill Your Carry",
		body = "Strip 2 or 3 more objects on foot to load your carry bag before heading back.",
		goals = { "strip_more" },
		place = "Crate",
	},
	{
		id = "first_sale",
		timeLabel = "1:30",
		minSeconds = 90,
		maxSeconds = 120,
		title = "First Sale",
		body = "Follow the Scrap Dealer marker and park on the sell pad for your first cash payout.",
		goals = { "sell", "sell_load" },
		place = "LocalScrapDealer",
	},
	{
		id = "free_pickup",
		timeLabel = "2:00",
		minSeconds = 120,
		maxSeconds = 180,
		title = "Free Starter Truck",
		body = "Grab your free Starter Pickup at the Starter Garage to haul heavy roadside salvage.",
		goals = { "get_pickup" },
		place = "StarterGarage",
	},
	{
		id = "first_wreck",
		timeLabel = "3:00",
		minSeconds = 180,
		maxSeconds = 360,
		title = "Roadside Wrecks",
		body = "Drive out to Open Country wrecks and tow or load bigger salvage back to the Dealer.",
		goals = { "haul" },
		place = "Wreck",
	},
	{
		id = "cutting_torch",
		timeLabel = "6:00",
		minSeconds = 360,
		maxSeconds = 480,
		title = "First Tool Upgrade",
		body = "Buy the Cutting Torch ($150) at Miller's Hardware to cut every wreck in fewer steps.",
		goals = { "buy_tool", "use_torch" },
		place = "MillersHardware",
	},
	{
		id = "first_yard",
		timeLabel = "8:00",
		minSeconds = 480,
		maxSeconds = 720,
		title = "Your Yard Machine",
		body = "Get a Sorting Conveyor or Utility Trailer and place your first machine in your Yard.",
		goals = { "buy_machine", "place_machine", "process", "buy_trailer", "buy_press" },
		place = "Yard",
	},
	{
		id = "tier1_horizon",
		timeLabel = "12:00",
		minSeconds = 720,
		maxSeconds = 900,
		title = "Tier 1 & New Roads",
		body = "Push over Tier 1 to unlock Contracts, bigger shop rigs, and open-world routes.",
		goals = { "reach_tier1", "first_contract", "buy_big_truck", "upgrade" },
		place = "LocalScrapDealer",
	},
} :: { SessionCard }

function Guide.cardForSession(elapsedSeconds: number, goalId: string?, tier: number?): SessionCard?
	if typeof(tier) == "number" and tier >= 2 then
		return nil
	end
	if
		typeof(elapsedSeconds) ~= "number"
		or elapsedSeconds < 0
		or elapsedSeconds > Guide.FIRST_15_WINDOW_SECONDS
	then
		return nil
	end
	if typeof(goalId) == "string" and goalId ~= "" then
		for _, card in Guide.FIRST_15_CARDS do
			for _, g in card.goals do
				if g == goalId then
					return card
				end
			end
		end
	end
	for _, card in Guide.FIRST_15_CARDS do
		if elapsedSeconds >= card.minSeconds and elapsedSeconds < card.maxSeconds then
			return card
		end
	end
	return Guide.FIRST_15_CARDS[#Guide.FIRST_15_CARDS]
end

function Guide.motionBobOffset(clockSeconds: number, reducedMotion: boolean): number
	if reducedMotion then
		return 0
	end
	return math.sin(clockSeconds * 4) * 0.6
end

function Guide.ringPulseScale(clockSeconds: number, reducedMotion: boolean): (number, number)
	if reducedMotion then
		return 1, 0.35
	end
	local wave = 0.5 + 0.5 * math.sin(clockSeconds * 3.5)
	return 0.94 + wave * 0.14, 0.25 + wave * 0.25
end

return Guide
