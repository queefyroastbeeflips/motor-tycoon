--!strict
-- Onboarding objectives. Steps are completed by game events (ObjectiveService.report), in any order;
-- the HUD shows the first unfinished one. Rewards are test values: see docs/ECONOMY.md pacing notes.

export type Objective = {
	id: string, -- also the event name services report
	text: string,
	reward: number,
}

local Objectives: { Objective } = {
	{ id = "salvage", text = "Hold E on a crate twice to dismantle it", reward = 25 },
	{ id = "sell", text = "Sell your materials at the Local Scrap Dealer", reward = 75 },
	{
		id = "buy_machine",
		text = "Save $400 and buy a Sorting Conveyor (Ironworks Equipment)",
		reward = 0,
	},
	{
		id = "place_machine",
		text = "At your yard: press Yard, then Place, then click the ground",
		reward = 50,
	},
	{ id = "process", text = "Run 10 Mixed Scrap through your machine", reward = 50 },
	{ id = "get_pickup", text = "Get your free pickup at the Starter Garage", reward = 0 },
	{
		id = "haul",
		text = "Drive your pickup beside a Car Wreck, then dismantle it",
		reward = 150,
	},
	-- Career goals after the tutorial (also completed by game events, in any order).
	{ id = "buy_trailer", text = "Buy a Utility Trailer at County Trailer Sales", reward = 75 },
	{ id = "buy_press", text = "Buy a Metal Press at Ironworks Equipment", reward = 100 },
	{ id = "reach_tier1", text = "Earn $1,500 in total sales to reach Tier 1", reward = 100 },
	{ id = "buy_big_truck", text = "Buy a bigger truck at Westfield Motors", reward = 200 },
	{
		id = "first_contract",
		text = "Deliver a contract from the Contract Board in town",
		reward = 100,
	},
	{ id = "buy_tool", text = "Buy a tool at Miller's Hardware", reward = 50 },
}

return Objectives
