-- G63: RegionWelcomeHelper only welcomes a place once per session.
local load = newServer({}, nil)
local H = load("RegionWelcomeHelper")
local seen = {}
check(
	H.visit(seen, "Ironworks District") == "Welcome to Ironworks District",
	"first visit welcomes"
)
check(H.visit(seen, "Ironworks District") == nil, "second visit is silent")
check(H.visit(seen, "Westfield") == "Welcome to Westfield", "another place welcomes")
check(H.visit(seen, nil) == nil and H.visit(seen, "") == nil, "open country is silent")
