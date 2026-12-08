--!strict
-- Landmarks (map lane, PLANNER item Z, docs/MAP_LANE.md M5): nine named places, three per launch region.
-- Each one is built in World/LandmarkBuilder, tagged "Landmark" with attributes LandmarkId, DisplayName and Region, and
-- discovered by walking or driving within DISCOVER_RADIUS of its position. A discovery is a Codex entry in the
-- Places group (Config/Codex), which pays the first-visit bonus once per profile and saves in discoveries.
-- Positions are ground level. Footprints are half-sizes of the square each landmark keeps clear (MapAudit).

export type Landmark = {
	id: string,
	displayName: string,
	region: string,
	position: Vector3,
	footprint: number,
	onRoad: boolean?, -- the landmark crosses a road on purpose (the rail crossing)
	blurb: string,
}

local Landmarks = {}

Landmarks.DISCOVER_RADIUS = 30
Landmarks.ROAD_REACH = 150 -- every landmark is this close to a road (studs of clearance)

Landmarks.list = {
	{
		id = "WaterTower",
		displayName = "Westfield Water Tower",
		region = "Westfield",
		position = Vector3.new(270, 0, 230),
		footprint = 14,
		blurb = "The tallest thing for miles. You can see it from the yards.",
	},
	{
		id = "DriveInSign",
		displayName = "Moonlight Drive-In",
		region = "Westfield",
		position = Vector3.new(-215, 0, 200),
		footprint = 45,
		blurb = "Now showing: nothing, and it has been for years.",
	},
	{
		id = "RailCrossing",
		displayName = "Old Rail Crossing",
		region = "Westfield",
		position = Vector3.new(250, 0, -84),
		footprint = 45,
		onRoad = true,
		blurb = "A boxcar nobody moved. The tracks cross the highway like they own it.",
	},
	{
		id = "RadioMast",
		displayName = "Ironworks Radio Mast",
		region = "Ironworks",
		position = Vector3.new(1060, 0, 1255),
		footprint = 30,
		blurb = "The red light still blinks. Nobody knows who pays for the power.",
	},
	{
		id = "GrainSilo",
		displayName = "Ridge Grain Silos",
		region = "Ironworks",
		position = Vector3.new(760, 0, 1240),
		footprint = 24,
		blurb = "Three silos, and the tall one has a lamp on top like a lighthouse.",
	},
	{
		id = "CollapsedBridge",
		displayName = "Collapsed Bridge",
		region = "Ironworks",
		position = Vector3.new(620, 0, 1110),
		footprint = 30,
		blurb = "Over a creek that dried up before the bridge fell down.",
	},
	{
		id = "GasStation",
		displayName = "Ruined Gas Station",
		region = "PineRidge",
		position = Vector3.new(-650, 0, 1150),
		footprint = 24,
		blurb = "Half the sign is gone. The pumps still think it is 1987.",
	},
	{
		id = "WindTurbine",
		displayName = "Broken Wind Turbine",
		region = "PineRidge",
		position = Vector3.new(-610, 0, 1400),
		footprint = 20,
		blurb = "One blade left. It stopped turning a long time ago.",
	},
	{
		id = "GravelPit",
		displayName = "Old Gravel Pit",
		region = "PineRidge",
		position = Vector3.new(-900, 0, 1050),
		footprint = 40,
		blurb = "Looks deeper than it is. The dump truck never left.",
	},
} :: { Landmark }

function Landmarks.get(id: string): Landmark?
	for _, landmark in Landmarks.list do
		if landmark.id == id then
			return landmark
		end
	end
	return nil
end

function Landmarks.ids(): { string }
	local ids = {}
	for _, landmark in Landmarks.list do
		table.insert(ids, landmark.id)
	end
	return ids
end

function Landmarks.count(): number
	return #Landmarks.list
end

return Landmarks
