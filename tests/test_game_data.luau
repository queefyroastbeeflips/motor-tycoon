-- Config tables must agree with each other, and processing must not become a money printer.
local load = newServer({}, nil)
local Materials, Machines, Shops, Contracts =
	load("Materials"), load("Machines"), load("Shops"), load("Contracts")

for id, m in Materials do
	check(m.id == id, "material id " .. id)
	check(
		m.processedInto == nil or Materials[m.processedInto],
		id .. " processes into a real material"
	)
end
for id, machine in Machines do
	check(machine.id == id and machine.price > 0, "machine " .. id)
	for _, r in machine.recipes do
		local input, output = Materials[r.input], Materials[r.output]
		check(input and output, id .. " recipe materials exist")
		check(r.inputQty >= 1 and r.outputQty >= 1 and r.seconds > 0, id .. " recipe numbers")
		local ratio = output.rawValue * r.outputQty / (input.rawValue * r.inputQty)
		check(ratio >= 1 and ratio <= 1.35, id .. " premium out of range: " .. ratio)
	end
end
for shopId, shop in Shops do
	for _, item in shop.items do
		check(item.price > 0, shopId .. " price")
		if item.kind == "Machine" then
			check(Machines[item.itemId], shopId .. " sells a real machine " .. item.itemId)
		end
	end
end
for _, materialId in Contracts.CONVOY_POOL do
	check(Materials[materialId], "convoy material " .. materialId)
end

-- A convoy payout never creates or loses a dollar.
for trial = 1, 3000 do
	local weights = {}
	for i = 1, math.random(1, 8) do
		weights[i] = math.random(1, 900)
	end
	local total, paid = math.random(1, 5000), 0
	for _, share in Contracts.convoySplit(weights, total) do
		check(share >= 0, "no negative share")
		paid += share
	end
	check(paid == total, "split adds up")
end
