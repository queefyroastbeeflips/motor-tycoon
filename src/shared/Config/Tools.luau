--!strict
-- Tools sold at Miller's Hardware (see Config/Shops). Ownership is saved as unlocks["owned_<id>"].
-- Effects are enforced on the server: HandCart in CargoService.carryLimit, CuttingTorch in SalvageService.

export type ToolDef = { id: string, name: string, blurb: string }

local Tools: { [string]: ToolDef } = {
	CuttingTorch = {
		id = "CuttingTorch",
		name = "Cutting Torch",
		blurb = "One fewer dismantle step on wrecks and appliances",
	},
	HandCart = { id = "HandCart", name = "Hand Cart", blurb = "Carry limit on foot 60 -> 100" },
	MetalDetector = {
		id = "MetalDetector",
		name = "Metal Detector",
		blurb = "Beeps near buried metal (HUD shows faint / strong / very strong)",
	},
	WinchRope = {
		id = "WinchRope",
		name = "Winch Rope",
		blurb = "Winch out of mud; light recoveries (800). Snaps if overstrained",
	},
	SteelCable = { id = "SteelCable", name = "Steel Cable", blurb = "Recoveries up to load 1600" },
	HeavyWinch = { id = "HeavyWinch", name = "Heavy Winch", blurb = "Recoveries up to load 3000" },
}

return Tools
