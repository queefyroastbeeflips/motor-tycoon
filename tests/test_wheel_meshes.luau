-- Wheel meshes: nothing is used until the tyre has an id; parts come out sorted with geometry; the rim turns on the right side.
local load = newServer({})
local M = load("WheelMeshes")
check(M.parts() == nil, "no ids, plain cylinder wheels")
M.IDS.Rim = "rbxassetid://2"
check(M.parts() == nil, "a rim alone is not enough, the tyre is required")
M.IDS.Tyre = "rbxassetid://1"
M.IDS.Brake = ""
M.IDS.Nope = "rbxassetid://9"
local list = M.parts()
check(list ~= nil and #list == 2, "empty and unknown parts are skipped")
check(list[1].name == "Rim" and list[2].name == "Tyre", "sorted by name")
check(list[2].size[2] == 3 and list[2].color[1] > 0, "geometry and look come along")
check(
	M.yaw(-1) == 0 and M.yaw(1) > 3,
	"right-hand wheels turn half a circle so the spokes face out"
)
