-- Codes (DETAILS_BOOK 13): once per player, end dates, small rewards only.
local load = newServer({}, nil)
local Codes = load("Codes")

local code, def, why = Codes.check(" launch ", {}, 1800000000)
check(code == "LAUNCH" and def ~= nil and why == nil, "typed in any case with spaces")
code, def, why = Codes.check("LAUNCH", { [Codes.key("LAUNCH")] = true }, 1800000000)
check(code == nil and why == "used", "once per player")
code, def, why = Codes.check("SCRAPPY", {}, 1803859200)
check(code == nil and why == "expired", "end date")
code, def, why = Codes.check("FREEMONEY", {}, 0)
check(code == nil and why == "unknown", "unknown code")
code, def, why = Codes.check(string.rep("A", 500), {}, 0)
check(why == "unknown", "very long input refused")
for name, c in Codes.LIST do
	check(Codes.normalize(name) == name, name .. " is already tidy")
	check(#name <= Codes.MAX_LENGTH, name .. " short enough")
	if c.reward.kind == "coins" then
		check(
			(c.reward.amount or 0) > 0 and (c.reward.amount or 0) < 1000,
			name .. " gives a little coin only"
		)
	end
end

-- CodeService.redeem: pays once, saves the used flag, refuses bad input without touching the profile.
do
	local data = { discoveries = {} :: { [string]: any } }
	local paid, notes, celebrations, dirty = {}, {}, {}, 0
	local loadSvc = newServer({
		DataService = {
			get = function()
				return data
			end,
			markDirty = function()
				dirty += 1
			end,
		},
		Ledger = {
			source = function(_, kind, amount)
				table.insert(paid, { kind = kind, amount = amount })
				return true
			end,
		},
		NotifyService = {
			send = function(_, text)
				table.insert(notes, text)
			end,
		},
		Remotes = {
			get = function()
				return {
					FireClient = function(_, _, payload)
						table.insert(celebrations, payload)
					end,
				}
			end,
		},
	}, nil)
	local CodeSvc = loadSvc("CodeService")
	local Cfg = loadSvc("Codes")
	Cfg.LIST.SCRAPPY.expires = 4000000000 -- keep the coin code alive whatever the real date is
	local p: any = { UserId = 1 }

	check(
		CodeSvc.redeem(p, 5) == false and CodeSvc.redeem(p, "") == false,
		"non-string and empty refused"
	)
	check(#paid == 0 and dirty == 0 and #notes == 0, "bad type touches nothing")
	check(
		CodeSvc.redeem(p, "freemoney") == false and #notes == 1,
		"unknown code refused with a notice"
	)
	check(CodeSvc.redeem(p, " scrappy ") == true, "coin code redeems")
	check(#paid == 1 and paid[1].kind == "code" and paid[1].amount == 500, "paid once as kind code")
	check(
		data.discoveries.code_SCRAPPY == true and dirty == 1,
		"used flag saved, profile marked dirty"
	)
	check(CodeSvc.redeem(p, "SCRAPPY") == false and #paid == 1, "second redeem pays nothing")
	check(#notes == 2 and #celebrations == 1, "second try is a notice, not a celebration")
	check(CodeSvc.redeem(p, "launch") == true and #paid == 1, "paint code pays no coins")
	check(data.discoveries.code_LAUNCH == true, "paint code flag saved")
	data = nil :: any
	check(CodeSvc.redeem(p, "SCRAPPY") == false, "no profile: refused, no error")
end
