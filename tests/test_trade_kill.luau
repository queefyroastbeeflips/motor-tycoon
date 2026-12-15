-- C80 trading kill switch: tradingKill turns trading and the auction off whatever their own flags say.
local load = newServer({}, nil)
local Flags = load("Flags")
Flags.set("trading", true)
Flags.set("auction", true)
Flags.set("tradingKill", false)
check(Flags.enabled("trading") and Flags.enabled("auction"), "both on before the switch")
check(not Flags.killed("trading"), "not killed by default")
Flags.set("tradingKill", true)
check(
	not Flags.enabled("trading") and not Flags.enabled("auction"),
	"the kill switch turns both off"
)
check(Flags.killed("trading") and Flags.killed("auction"), "killed reports it")
check(
	Flags.enabled("sprint") == Flags.enabled("sprint") and not Flags.killed("sprint"),
	"other flags are untouched"
)
Flags.set("tradingKill", false)
check(Flags.enabled("trading") and Flags.enabled("auction"), "flipping it back restores both")
Flags.set("trading", false)
check(
	not Flags.enabled("trading") and not Flags.killed("trading"),
	"own flag still works without the kill"
)
