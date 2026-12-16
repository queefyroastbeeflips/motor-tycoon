--!strict
-- C74 wreck stories: a short found-history revealed when a wreck is salvaged. Pure helpers; WreckStoryService saves
-- the logbook in data.discoveries["story_<id>"] (no schema change). Collecting stories pays small one-time rewards.
local WreckStories = {}

export type Story = { id: number, plate: string, note: string, cause: string }

-- Only real wrecks tell stories (not crates or appliances).
WreckStories.WRECK_TYPES = {
	CarWreck = true,
	PileupWreck = true,
	NightWreck = true,
	StormWreck = true,
	GhostWreck = true,
	RadioWreck = true,
} :: { [string]: boolean }

WreckStories.LIST = {
	{
		id = 1,
		plate = "Plate KR-2291",
		note = "Delivery driver Hal parked it for a coffee in 1994.",
		cause = "The brakes gave out on the hill.",
	},
	{
		id = 2,
		plate = "Plate BN-0417",
		note = "A note on the seat: 'Back by supper, Mara.'",
		cause = "A flooded ford took the engine.",
	},
	{
		id = 3,
		plate = "Plate TQ-8830",
		note = "Farmer Odell used it to haul feed.",
		cause = "Rust ate the frame in the shed.",
	},
	{
		id = 4,
		plate = "Plate ZZ-1002",
		note = "The glovebox holds a race ticket stub.",
		cause = "Pushed too hard on the last lap.",
	},
	{
		id = 5,
		plate = "Plate MV-5546",
		note = "Belongs to a salesman who sold everything but this.",
		cause = "A rear axle snapped on gravel.",
	},
	{
		id = 6,
		plate = "Plate HJ-7301",
		note = "A child's drawing is taped to the dash.",
		cause = "It slid on ice and nobody came back.",
	},
	{
		id = 7,
		plate = "Plate PL-3318",
		note = "Night shift hauler, always late.",
		cause = "A blown tire at 3 a.m.",
	},
	{
		id = 8,
		plate = "Plate RD-9064",
		note = "The owner left a map with one circle on it.",
		cause = "Ran dry of fuel miles from town.",
	},
	{
		id = 9,
		plate = "Plate WC-2750",
		note = "A mechanic's tool roll is still on the back seat.",
		cause = "The jack slipped and it rolled.",
	},
	{
		id = 10,
		plate = "Plate FS-1189",
		note = "Church bake sale sticker on the bumper.",
		cause = "A deer on the bend.",
	},
	{
		id = 11,
		plate = "Plate GA-6623",
		note = "Scratched into the door: 'Ruth was here'.",
		cause = "Lost in the fog on the ridge road.",
	},
	{
		id = 12,
		plate = "Plate DM-4472",
		note = "Owner bought it with his first pay and never sold it.",
		cause = "The transmission burned out.",
	},
	{
		id = 13,
		plate = "Plate SX-0095",
		note = "Cab full of unopened mail.",
		cause = "Stuck in the bog and left behind.",
	},
	{
		id = 14,
		plate = "Plate LK-3907",
		note = "A radio dial still set to the old station.",
		cause = "The storm washed the road out.",
	},
	{
		id = 15,
		plate = "Plate YE-8815",
		note = "Hand-painted flames on the hood.",
		cause = "Raced a train, lost by a second.",
	},
	{
		id = 16,
		plate = "Plate CU-5260",
		note = "A thermos of long-cold tea in the holder.",
		cause = "Overheated on the long climb.",
	},
	{
		id = 17,
		plate = "Plate NB-7741",
		note = "Towed here once and forgotten.",
		cause = "Three owners, four breakdowns, no regrets.",
	},
	{
		id = 18,
		plate = "Plate AQ-1936",
		note = "A wedding ribbon is still tied to the mirror.",
		cause = "The bridge was out and the sign was down.",
	},
	{
		id = 19,
		plate = "Plate OT-6408",
		note = "The seat was cut to fit a very tall driver.",
		cause = "Hit a rock in the dark.",
	},
	{
		id = 20,
		plate = "Plate IE-2083",
		note = "A logbook in the glovebox with every fuel stop.",
		cause = "Retired with honors, then abandoned.",
	},
	{
		id = 21,
		plate = "Plate DB-1101",
		note = "A water canteen, still full, hangs from the mirror.",
		cause = "The radiator boiled dry a mile from the well.",
	},
	{
		id = 22,
		plate = "Plate SW-7742",
		note = "Postcards from every town on the old desert road.",
		cause = "A dust cloud hid the washout.",
	},
	{
		id = 23,
		plate = "Plate GH-0610",
		note = "The front seat is buried in a drift of fine sand.",
		cause = "Left when the town emptied overnight.",
	},
	{
		id = 24,
		plate = "Plate RN-3359",
		note = "A prospector's pan and a hand-drawn map under the seat.",
		cause = "The map was wrong by one canyon.",
	},
	{
		id = 25,
		plate = "Plate HT-9087",
		note = "Someone painted 'Sun-Baked Special' on the door.",
		cause = "The paint outlived the engine.",
	},
	{
		id = 26,
		plate = "Plate OL-4426",
		note = "A bus ticket to the coast, never punched.",
		cause = "Stalled at the edge of the storm line.",
	},
} :: { Story }

-- Logbook milestones: stories collected -> coins (paid once each). Test values.
WreckStories.MILESTONES = {
	{ count = 5, money = 150 },
	{ count = 10, money = 400 },
	{ count = 20, money = 1200 },
} :: { { count: number, money: number } }

function WreckStories.key(id: number): string
	return "story_" .. id
end

function WreckStories.milestoneKey(count: number): string
	return "story_milestone_" .. count
end

function WreckStories.isWreck(typeId: string): boolean
	return WreckStories.WRECK_TYPES[typeId] == true
end

function WreckStories.countFound(discoveries: { [string]: any }): number
	local n = 0
	for _, s in WreckStories.LIST do
		if discoveries[WreckStories.key(s.id)] == true then
			n += 1
		end
	end
	return n
end

-- The next story this player has not read. Order differs per player (userId) but is stable for the same player.
function WreckStories.next(discoveries: { [string]: any }, userId: number): Story?
	local count = #WreckStories.LIST
	local offset = userId % count
	for i = 0, count - 1 do
		local story = WreckStories.LIST[(offset + i) % count + 1]
		if discoveries[WreckStories.key(story.id)] ~= true then
			return story
		end
	end
	return nil
end

function WreckStories.text(story: Story): string
	return string.format("%s. %s %s", story.plate, story.note, story.cause)
end

return WreckStories
