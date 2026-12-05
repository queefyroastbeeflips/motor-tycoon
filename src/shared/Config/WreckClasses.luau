--!strict
-- WreckClasses (V2-14): which class a road wreck comes back as, and what it looks like. Data only; the parts each
-- class gives are in PartCatalog.CLASSES. All numbers are TEST VALUES.
-- Classic is not listed: it belongs to barn finds (V2-15).

export type Look = {
	weight: number, -- share of respawns
	size: Vector3,
	tow: number, -- 0..1, how much it slows the tow truck
	name: string,
}

local WreckClasses = {}

WreckClasses.ORDER = { "Compact", "Sedan", "SUV", "Van", "Pickup", "Bus", "Industrial" }

WreckClasses.LOOKS = {
	Compact = { weight = 25, size = Vector3.new(5, 2.6, 9), tow = 0.45, name = "Compact Wreck" },
	Sedan = { weight = 38, size = Vector3.new(6, 3, 12), tow = 0.6, name = "Car Wreck" },
	SUV = { weight = 12, size = Vector3.new(6.5, 4, 12), tow = 0.7, name = "SUV Wreck" },
	Van = { weight = 9, size = Vector3.new(6.5, 5, 13), tow = 0.75, name = "Van Wreck" },
	Pickup = { weight = 10, size = Vector3.new(6.5, 3.6, 13), tow = 0.7, name = "Pickup Wreck" },
	Bus = { weight = 3, size = Vector3.new(7, 6, 18), tow = 0.9, name = "Bus Wreck" },
	Industrial = { weight = 3, size = Vector3.new(7, 4, 11), tow = 0.85, name = "Industrial Wreck" },
} :: { [string]: Look }

-- roll is 0..1.
function WreckClasses.pick(roll: number): string
	local total = 0
	for _, class in WreckClasses.ORDER do
		total += WreckClasses.LOOKS[class].weight
	end
	local left = roll * total
	for _, class in WreckClasses.ORDER do
		left -= WreckClasses.LOOKS[class].weight
		if left < 0 then
			return class
		end
	end
	return "Sedan"
end

return WreckClasses
