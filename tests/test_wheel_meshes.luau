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

-- G133: Wheel slot coverage (Tyre/Rim/Brake), pre-upload readiness, zero-ID fallback, and valid ID formats.
check(#M.SLOTS == 3, "WheelMeshes covers all 3 wheel slots (Tyre, Rim, Brake)")
for _, slot in { "Tyre", "Rim", "Brake" } do
	check(M.GEOMETRY[slot] ~= nil, slot .. " has GEOMETRY entry")
	check(M.LOOK[slot] ~= nil, slot .. " has LOOK entry")
end
check(M.yaw(nil :: any) == 0, "yaw(nil) safely returns 0")

M.IDS = {}
check(not M.isReady(), "pre-upload WheelMeshes.isReady() is false")
local baseline = M.readinessSummary()
check(
	baseline.total == 3
		and #baseline.ready == 0
		and #baseline.missing == 3
		and #baseline.invalid == 0,
	"pre-upload readinessSummary reports 3 missing slots and 0 invalid"
)

for _, badId in
	{
		"",
		"   ",
		0,
		"0",
		"rbxassetid://0",
		"rbxassetid://",
		"rbxassetid://bad",
		-1,
		1.5,
		nil :: any,
	}
do
	check(not M.isValidAssetId(badId), "invalid wheel asset id rejected: " .. tostring(badId))
	M.IDS.Tyre = badId
	check(M.parts() == nil, "Tyre with zero/empty/invalid id yields nil parts")
end

M.IDS = { Tyre = 111 :: any, Rim = 0 :: any, Brake = "rbxassetid://0" }
local tyreOnly = M.parts()
check(
	tyreOnly ~= nil and #tyreOnly == 1 and tyreOnly[1].id == "rbxassetid://111",
	"valid numeric Tyre normalizes while zero Rim/Brake are skipped"
)
check(not M.isReady(), "WheelMeshes is not fully ready without Rim and Brake")

M.IDS = {
	Tyre = 111 :: any,
	Rim = "222",
	Brake = "rbxassetid://333",
}
check(M.isReady(), "all 3 wheel slots populated -> isReady() true")
local fullList = M.parts()
check(fullList ~= nil and #fullList == 3, "all 3 wheel parts returned")
check(
	fullList ~= nil
		and fullList[1].name == "Brake"
		and fullList[1].id == "rbxassetid://333"
		and fullList[2].name == "Rim"
		and fullList[2].id == "rbxassetid://222"
		and fullList[3].name == "Tyre"
		and fullList[3].id == "rbxassetid://111",
	"all 3 wheel slots normalized and sorted"
)
local fullSummary = M.readinessSummary()
check(
	#fullSummary.ready == 3 and #fullSummary.missing == 0 and #fullSummary.invalid == 0,
	"readinessSummary reports all 3 wheel slots ready"
)

M.IDS = { Tyre = "bad_tyre" }
local badSummary = M.readinessSummary()
check(#badSummary.invalid == 1 and badSummary.invalid[1] == "Tyre", "flags malformed Tyre id")
M.IDS = {}
