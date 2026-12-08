-- Car meshes: nothing is used until ids exist; parts come out sorted with their geometry.
local load = newServer({})
local M = load("CarMeshes")
check(M.parts("TowTruck") == nil, "no ids, no mesh body")
M.IDS.TowTruck =
	{ Body = "rbxassetid://1", Boom = "rbxassetid://2", Nope = "rbxassetid://3", Glass = "" }
local list = M.parts("TowTruck")
check(list ~= nil and #list == 2, "unknown and empty parts are skipped")
check(list[1].name == "Body" and list[2].name == "Boom", "sorted by name")
check(list[1].size[3] > 10, "geometry comes along")
check(M.parts("StarterPickup") == nil, "a vehicle with no mesh set is untouched")
