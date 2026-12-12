--!strict
-- Onboarding objectives. Steps are completed by game events (ObjectiveService.report), in any order;
-- the HUD shows the first unfinished one. Rewards are test values: see docs/ECONOMY.md pacing notes.

export type Objective = {
	id: string, -- also the event name services report
	text: string,
	reward: number,
}

local Objectives: { Objective } = {
	-- The first 15 minutes (docs/LAUNCH_SPECS.md L11, script in docs/DETAILS_BOOK.md section 1): the pickup by step 4,
	-- the Cutting Torch as the first purchase. Ids that existed before keep their names so saved progress stays valid.
	{ id = "salvage", text = "Hold the strip prompt on a crate", reward = 25 },
	{ id = "strip_more", text = "Strip two more things", reward = 25 },
	{ id = "sell", text = "Sell your scrap at the Scrap Dealer", reward = 75 },
	{ id = "get_pickup", text = "Get your free pickup at the Starter Garage", reward = 0 },
	{ id = "haul", text = "Drive to a Car Wreck and strip it into your truck", reward = 150 },
	{ id = "sell_load", text = "Sell your load at the Scrap Dealer", reward = 50 },
	{ id = "buy_tool", text = "Buy a Cutting Torch at Miller's Hardware ($150)", reward = 50 },
	{ id = "use_torch", text = "Get a cutting tool and strip an appliance or wreck", reward = 25 },
	{
		id = "buy_machine",
		text = "Buy a Sorting Conveyor at Ironworks Equipment ($400)",
		reward = 0,
	},
	{ id = "place_machine", text = "Place your Sorting Conveyor from the Yard menu", reward = 50 },
	{ id = "process", text = "Run 10 Mixed Scrap in your Sorting Conveyor", reward = 50 },
	{ id = "reach_tier1", text = "Earn $1,500 in sales to reach Tier 1", reward = 100 },
	-- Career goals after the tutorial (also completed by game events, in any order).
	{ id = "first_contract", text = "Deliver a contract from the Contract Board", reward = 100 },
	{ id = "buy_trailer", text = "Buy a Utility Trailer at County Trailer Sales", reward = 75 },
	{ id = "buy_press", text = "Buy a Metal Press at Ironworks Equipment", reward = 100 },
	{ id = "buy_big_truck", text = "Buy a bigger truck at Westfield Motors", reward = 200 },
}

return Objectives
