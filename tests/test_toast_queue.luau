local load = newServer({})
local Toast = load("ToastQueue")
local pending = {}

check(not Toast.push(pending, "Active", "Active"), "active duplicates are ignored")
check(Toast.push(pending, nil, "First"), "first notice is accepted")
check(not Toast.push(pending, nil, "First"), "pending duplicates are ignored")
Toast.push(pending, nil, "Second")
Toast.push(pending, nil, "Third")
Toast.push(pending, nil, "Fourth")
check(
	#pending == 3 and pending[1] == "Second" and pending[3] == "Fourth",
	"stale notices drop first"
)
check(Toast.tone("FULL LOAD! +5% bonus: +$30") == "positive", "full load is positive")
check(Toast.tone("Your truck is full.") == "warning", "capacity refusal is a warning")
