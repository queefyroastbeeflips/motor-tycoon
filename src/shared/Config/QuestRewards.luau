--!strict
-- C104 real quest rewards (Config/Story.reward is flavour only). Coins are TEST VALUES, paid once through Ledger kind
-- "quest". unlock keys are discovery keys the other lanes read. ledgerPage feeds the Codex "Ledger" page.
local QuestRewards = {}

export type Reward = { coins: number, discovery: string?, ledgerPage: number? }

QuestRewards.BY_QUEST = {
	GusWeights = { coins = 1500, discovery = "toll_free" },
	PeteHeatTest = { coins = 1500, discovery = "foundry_tunnel" },
	PeteSlag = { coins = 2500, ledgerPage = 2 },
	HollisHeavy = { coins = 2500, ledgerPage = 1 },
	ReedBell = { coins = 3000, ledgerPage = 4 },
	TessaRig = { coins = 4000, discovery = "pass_rig" },
	DustyNeon = { coins = 4000, ledgerPage = 3 },
} :: { [string]: Reward }

return QuestRewards
