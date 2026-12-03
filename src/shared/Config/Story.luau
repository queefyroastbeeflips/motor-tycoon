--!strict
-- Story: every player-facing word of "The Last Haul" (docs/MAP_STORY.md). Data only, no logic. The map lane places
-- the people and plates; dialogue UI, quest state and rewards belong to the build lane (QUESTIONS.md Q9).
-- All of it is optional: nobody is slowed or blocked by not reading it. Writing rule for plates: one fact, one joke
-- or one pang, under 120 characters, no two in the same voice.

export type Npc = {
	name: string,
	region: string, -- Regions id, or the place name for spots outside the three launch regions
	place: string,
	lines: { string }, -- lines[1] is the greeting; the rest are repeat visits in order, then they loop
}

export type Step = { text: string, kind: string, target: string, count: number }

export type Quest = {
	title: string,
	giver: string, -- NpcId
	steps: { Step },
	reward: string, -- flavor only here; numbers are decided in docs/MAP_BALANCE_AND_ROBUX.md
}

export type Plate = { name: string, text: string }

local Story = {}

-- Quest step kinds the build lane has to support.
Story.STEP_KINDS = { "haul", "tow", "find", "survive", "talk" }

Story.npcs = {
	Dave = {
		name = "Dave",
		region = "Westfield",
		place = "Dave's Garage",
		lines = {
			"Hey. Don't mind me, I'm telling the engine it's doing great. It is not doing great.",
			"The Guild used to run every road out here. Forty haulers. I knew most of them.",
			"If you ever find a license plate in the dirt, bring it by. I like to know who it was.",
			"Marlowe kept a Ledger. Five pages. Nobody saw him after the snow came in.",
		},
	},
	Pip = {
		name = "Pip",
		region = "Westfield",
		place = "Starter field",
		lines = {
			"You're new. Hold E on a crate and keep holding. It's like waiting for toast.",
			"I'm not racing you. I'm just going the same way, faster.",
			"I have seen things in Ironworks. A crane. It looked at me.",
			"I got here first. Don't tell me I didn't.",
		},
	},
	OldGusPenny = {
		name = "Old Gus Penny",
		region = "Bridge",
		place = "Rusty Mile Toll Bridge",
		lines = {
			"Toll's by the kilo. I weigh the truck, the cargo, and your attitude.",
			"Lost my three brass weights. Now I charge by guess. Bad for business, good for arguing.",
			"One's in the gorge, one's under the jump ramp, one's in a rusted car out on the slag. Not that I'm asking.",
			"Scale's fair now. Don't get used to it.",
		},
	},
	CinderPete = {
		name = "Cinder Pete",
		region = "OldSmokey",
		place = "Smelter shack",
		lines = {
			"Smell that? That's the mountain. I'm very proud of it.",
			"Sit on my porch for one Rumble without moving that truck and I'll show you the tunnel.",
			"The schedule's on my wall. I painted it myself. The sixes look like nines.",
			"Five slag molds from the Foundry, during Quiet only. I don't want to explain you to your mother.",
		},
	},
	TessaTorque = {
		name = "Tessa 'Torque' Ruiz",
		region = "Dustbowl",
		place = "Salt Flats waystation",
		lines = {
			"That pickup will not make the pass. I'm not being mean. I've seen the pass.",
			"Twelve engine blocks from the Quarry and I'll build you a rig. Not for money. For principle.",
			"No rig? Take the long way, across the river crossing. It's slow and it smells but it's honest.",
			"My phone's cracked, my coffee's cold, and your suspension is perfect. Go.",
		},
	},
	RangerBirch = {
		name = "Ranger Birch",
		region = "PineRidge",
		place = "Fire lookout tower",
		lines = {
			"Birch. Not Bob. Just Birch.",
			"Three drivers took the logging track last winter. Haven't seen them since. My truck has no tow hook.",
			"You've got a tow hook. I'm not saying anything. I'm looking at the horizon.",
			"I never gave you this. Go on.",
		},
	},
	RadioRosa = {
		name = "Radio Rosa",
		region = "Radio",
		place = "The crackle in the north",
		lines = {
			"Good evening, night shift. This is Rosa, talking to someone out there, possibly you.",
			"Riddle for the road: I have a gate but no fence, a key but no lock. Where the snow starts.",
			"The signal clears for people who keep driving north. That's the whole trick.",
			"This has been Rosa. Don't text and drive. Please do tow and drive.",
		},
	},
	CaptainReed = {
		name = "Captain Reed",
		region = "LakeRust",
		place = "Lake Rust pier",
		lines = {
			"I have one good story and nine bad ones. The ferry's free, the story's not.",
			"My boat's bell is at the bottom of the lake. Bring it up and I'll tell you the good one.",
			"There's a truck on the island that never belonged to anyone. Nobody's brave enough to look.",
			"The good story? It had a better ending before I told it.",
		},
	},
	Dusty = {
		name = "Dusty",
		region = "Dustbowl",
		place = "Dustbowl motel",
		lines = {
			"Welcome to Dustbowl! Population: plenty. Don't look at the other buildings.",
			"The neon sign lost three letters in the last wind. Business has been, how do you say, quiet.",
			"Find the letters and I'll give you page three. It's a very nice page.",
			"Guests always say they'll be back. They always are, in a way.",
		},
	},
	GrannyMire = {
		name = "Granny Mire",
		region = "Bogwater",
		place = "Boardwalk hut",
		lines = {
			"Tow's a flat fee plus the mud. The mud is heavy.",
			"My delivery truck is in the deep mud. Don't look at me like that, it was a good truck.",
			"Boardwalk key's on the hook. You earn it, you don't borrow it.",
			"Wipe your tires. I mean it. I can tell.",
		},
	},
	FlashFinnegan = {
		name = "Flash Finnegan",
		region = "Westfield",
		place = "Salvage Speedway",
		lines = {
			"LADIES AND GENTLEMEN, A NEW CHALLENGER HAS ENTERED THE SPEEDWAY!",
			"The clock does not lie, but it does exaggerate!",
			"Trophy pads are on the infield. Touch one, you are a legend. Touch two, you are insufferable.",
			"I've been announcing this race for eleven years. Nobody has asked me to stop. Nobody has asked at all.",
		},
	},
	HollisVoss = {
		name = "Hollis Voss",
		region = "Quarry",
		place = "Crusher plant",
		lines = {
			"Forty-one wrecks in the deep pile. Blast at four. Math is not on your side.",
			"Ten heavy wrecks out before the blast. I pay in numbers. You'll like the numbers.",
			"Deep Cut permit's in the shed. Sign here, here, and here. Don't read it.",
			"Page one of the Ledger's behind the desk. It's got coffee on it. I'm sorry about the coffee.",
		},
	},
	MarlowFinch = {
		name = "Marlowe Finch",
		region = "Whiteout",
		place = "Ski lodge",
		lines = {
			"You came a long way. I'm sorry about the snow.",
			"I took the Ledger so the Guild couldn't be sold. I'm not sure I was right.",
			"Restore it, or let it go. Either way, somebody's going to miss something.",
			"You can change your mind once a season. I changed mine four times.",
		},
	},
	MayorDelphineCho = {
		name = "Mayor Delphine Cho",
		region = "Westfield",
		place = "Town Square",
		lines = {
			"Westfield thanks you for your service. Westfield also has three jobs on the board for you.",
			"There's a bonus region today. Don't ask how I picked. I rolled a die. The die was fair.",
			"A mayor's job is mostly saying yes to signs. I say yes to a lot of signs.",
			"If you ever want to fund a fountain, I'll hear you out. Slowly.",
		},
	},
	NellTheNewsie = {
		name = "Nell the Newsie",
		region = "Westfield",
		place = "Town Square",
		lines = {
			"Extra, extra! The headline changes every week and so do I!",
			"This week's news: somebody parked on the highway again. Never learns.",
			"Don't tell the mayor I said that. She reads the paper. She IS the paper.",
			"Next week: probably weather. I'm just saying.",
		},
	},
	DrHattieBloom = {
		name = "Dr. Hattie Bloom",
		region = "Ironworks",
		place = "Ironworks lab",
		lines = {
			"Codex curator. I catalogue things people throw away. It is deeply rewarding.",
			"Bring me something I've never seen. I will be unbearably pleased.",
			"Every landmark you find goes in my notes. Every one. I count.",
			"Complete the book and I'll give you a title. It's a very good title.",
		},
	},
	VesperQuill = {
		name = "Vesper Quill",
		region = "Wilderness",
		place = "Wanders the roads",
		lines = {
			"Vesper Quill. I sell things you didn't know you wanted and some you do.",
			"I move around. The radio knows where. The radio is not always honest.",
			"Today's stock is limited, tomorrow's is different. I am not responsible for your regrets.",
			"Come back when you have something shiny. I'll try to be fair.",
		},
	},
	Moth = {
		name = "Moth",
		region = "OldSmokey",
		place = "Near the slag flats, night only",
		lines = {
			"Shh. Night wrecks don't like noise.",
			"I know where the good ones fall. Ask nicely.",
			"I was never here.",
			"If I'm here in the morning, I was never here either.",
		},
	},
	InspectorOddly = {
		name = "Inspector Oddly",
		region = "Westfield",
		place = "Scrap Exchange vault",
		lines = {
			"Inspector Oddly. I inspect. Something is odd. It is usually me.",
			"The vault answers to riddles, not money. Mostly because the money keeps getting stuck.",
			"First riddle: what do forty drivers have that nobody can drive? Take your time.",
			"I'll be here. I'm always here. It's a little worrying.",
		},
	},
} :: { [string]: Npc }

Story.quests = {
	GusWeights = {
		title = "The Missing Weights",
		giver = "OldGusPenny",
		steps = {
			{
				text = "Find the brass weight in Slag Gorge.",
				kind = "find",
				target = "WeightGorge",
				count = 1,
			},
			{
				text = "Find the brass weight under the Jump ramp.",
				kind = "find",
				target = "WeightJump",
				count = 1,
			},
			{
				text = "Find the brass weight in the rusted car on the Slag Flats.",
				kind = "find",
				target = "WeightFlats",
				count = 1,
			},
			{
				text = "Give Gus his weights back.",
				kind = "talk",
				target = "OldGusPenny",
				count = 1,
			},
		},
		reward = "Free passage over the Toll Bridge for good, and tolls become fair.",
	},
	PeteHeatTest = {
		title = "Sit Through the Rumble",
		giver = "CinderPete",
		steps = {
			{
				text = "Stay on Pete's porch for one full Rumble without moving your truck.",
				kind = "survive",
				target = "Rumble",
				count = 1,
			},
			{ text = "Talk to Pete.", kind = "talk", target = "CinderPete", count = 1 },
		},
		reward = "Access to the Foundry tunnel and the eruption schedule.",
	},
	TessaRig = {
		title = "Twelve Engine Blocks",
		giver = "TessaTorque",
		steps = {
			{
				text = "Haul 12 engine blocks from the Quarry to Tessa.",
				kind = "haul",
				target = "EngineBlock",
				count = 12,
			},
		},
		reward = "The Widowmaker Pass rig for your 4x4.",
	},
	BirchStranded = {
		title = "Three Drivers Up the Logging Track",
		giver = "RangerBirch",
		steps = {
			{
				text = "Tow the first stranded driver back to the lumber camp.",
				kind = "tow",
				target = "Stranded1",
				count = 1,
			},
			{
				text = "Tow the second stranded driver back to the lumber camp.",
				kind = "tow",
				target = "Stranded2",
				count = 1,
			},
			{
				text = "Tow the third stranded driver back to the lumber camp.",
				kind = "tow",
				target = "Stranded3",
				count = 1,
			},
			{ text = "Talk to Birch.", kind = "talk", target = "RangerBirch", count = 1 },
		},
		reward = "The Frost Key, and the way north.",
	},
	HollisHeavy = {
		title = "Before the Blast",
		giver = "HollisVoss",
		steps = {
			{
				text = "Haul 10 heavy wrecks out of the deep pile before the blast.",
				kind = "haul",
				target = "CarWreck",
				count = 10,
			},
		},
		reward = "Ledger page 1 and a Deep Cut permit.",
	},
	ReedBell = {
		title = "The Boat's Bell",
		giver = "CaptainReed",
		steps = {
			{
				text = "Recover the bell from the sunken wreck in Lake Rust.",
				kind = "find",
				target = "ReedBell",
				count = 1,
			},
			{
				text = "Bring the bell to Captain Reed.",
				kind = "talk",
				target = "CaptainReed",
				count = 1,
			},
		},
		reward = "Ledger page 4 and the good story.",
	},
	DustyNeon = {
		title = "Three Lost Letters",
		giver = "Dusty",
		steps = {
			{
				text = "Find the first lost neon letter.",
				kind = "find",
				target = "NeonA",
				count = 1,
			},
			{
				text = "Find the second lost neon letter.",
				kind = "find",
				target = "NeonB",
				count = 1,
			},
			{
				text = "Find the third lost neon letter.",
				kind = "find",
				target = "NeonC",
				count = 1,
			},
			{ text = "Bring the letters to Dusty.", kind = "talk", target = "Dusty", count = 1 },
		},
		reward = "Ledger page 3 and the Dustbowl garage.",
	},
	GrannyTow = {
		title = "Granny's Truck",
		giver = "GrannyMire",
		steps = {
			{
				text = "Tow Granny Mire's delivery truck out of the deep mud.",
				kind = "tow",
				target = "GrannyTruck",
				count = 1,
			},
		},
		reward = "Ledger page 5 and the Boardwalk key.",
	},
	PeteSlag = {
		title = "Five Slag Molds",
		giver = "CinderPete",
		steps = {
			{
				text = "Bring five slag molds out of the Foundry, during Quiet.",
				kind = "haul",
				target = "SlagMold",
				count = 5,
			},
		},
		reward = "Ledger page 2.",
	},
} :: { [string]: Quest }

-- The 40 plates of the Guild. Picking one up shows the line. Numbers 1..40 are fixed; the map places them in
-- later sessions (Quarry, Smokey, Whiteout and so on) and the first batch in the launch regions.
Story.plates = {
	[1] = {
		name = "Arlo Brandt",
		text = "Arrived with a map. Left with a better one. Never said whose.",
	},
	[2] = {
		name = "Nina Castellanos",
		text = "Tipped the toll keeper in sandwiches. Gus still talks about it.",
	},
	[3] = {
		name = "Ox Hargrove",
		text = "Carried a refrigerator on his back for a bet. Won. Lost the bet.",
	},
	[4] = { name = "June Tobin", text = "Hauled in the dark so nobody saw the dents." },
	[5] = {
		name = "Felix Marrow",
		text = "Kept a spreadsheet of every pothole. Eleven thousand rows.",
	},
	[6] = {
		name = "Cass Whitlock",
		text = "Loved two things: loud music and getting lost. Both at once.",
	},
	[7] = {
		name = "Wick Delaney",
		text = "Hauled a church bell to a tow yard in a snowstorm. Church bells do not tip well.",
	},
	[8] = { name = "Orla Fenn", text = "Named every truck she owned. Dave still has Gerald." },
	[9] = { name = "Teddy Ng", text = "Fastest in town on paper. The paper was a napkin." },
	[10] = {
		name = "Marisol Vega",
		text = "Only ever took the scenic route. Said the scenic route was the job.",
	},
	[11] = {
		name = "Hank Oduya",
		text = "Counted every bolt. Found the one that was missing. It was his.",
	},
	[12] = {
		name = "Ivy Lundqvist",
		text = "Drove with the windows down in January. Said the cold kept her honest.",
	},
	[13] = {
		name = "Bo Tanaka",
		text = "Never learned to back up. Always found a way to go forward.",
	},
	[14] = {
		name = "Rue Salazar",
		text = "Painted the same rusted fender four times. Never finished.",
	},
	[15] = {
		name = "Gil Abernathy",
		text = "Believed every pile of scrap was somebody's treasure. Usually right.",
	},
	[16] = {
		name = "Delia Roark",
		text = "Once towed a hearse at midnight. Both of them looked relieved.",
	},
	[17] = { name = "Kip Nakamura", text = "Kept a spare tire in his lunchbox. Nobody asked." },
	[18] = {
		name = "Sloane Pryce",
		text = "Said the quarry sings if you stand still. Nobody stood still.",
	},
	[19] = {
		name = "Prue Okonkwo",
		text = "Always parked facing the exit. Always the first out. Never explained why.",
	},
	[20] = {
		name = "Mick Dollard",
		text = "Cheerfully wrong about directions. Always arrived anyway.",
	},
	[21] = {
		name = "Zeb Alderman",
		text = "Collected hubcaps. Hung them like a chandelier. It was lovely.",
	},
	[22] = {
		name = "Tamsin Hale",
		text = "Left a note on every truck she passed: 'You've got this.'",
	},
	[23] = {
		name = "Rafe Ostrander",
		text = "Never once wore a seatbelt. Never once needed to. Allegedly.",
	},
	[24] = { name = "Lou Perrault", text = "Always carried a thermos. Never said what was in it." },
	[25] = { name = "Greta Voight", text = "Charged by the pound. Weighed the sandwiches too." },
	[26] = { name = "Ezra Calloway", text = "Left a toolbox in every town. Dave found six." },
	[27] = {
		name = "Hattie Nye",
		text = "Wrote poems on receipts. They were terrible. They were also kind.",
	},
	[28] = { name = "Bartleby", text = "Two thousand loads and not one of them on time." },
	[29] = { name = "Corrine Walsh", text = "The only hauler the mayor ever tipped." },
	[30] = { name = "Dex Ibarra", text = "Fixed everything with duct tape. Fixed it twice." },
	[31] = {
		name = "Marge Ellison",
		text = "Knew every road. Refused to give directions on principle.",
	},
	[32] = {
		name = "Sven Kowalczyk",
		text = "Hauled snow in July for a wedding. The cake survived.",
	},
	[33] = {
		name = "Jo Marsh",
		text = "Left a sandwich on the dashboard. It is still there. It is a plate of its own now.",
	},
	[34] = {
		name = "Oscar Pell",
		text = "Sang to the engine. The engine never sang back. He kept going.",
	},
	[35] = {
		name = "Wren Abara",
		text = "Slept in the truck bed under a tarp and called it a view.",
	},
	[36] = {
		name = "Ike Montrose",
		text = "Believed a good horn could fix any argument. Mostly right.",
	},
	[37] = {
		name = "Tilda Brandvold",
		text = "Collected license plates from every town. This is one of the ones she gave back.",
	},
	[38] = {
		name = "Quincy Ames",
		text = "Drove the long way every time. Said the shortcut was where trouble lived.",
	},
	[39] = { name = "Lena Sorokin", text = "Brought a dog on every haul. The dog got a plate too." },
	[40] = {
		name = "M. Finch",
		text = "If you are reading this, you were slower than me. Or faster. I stopped keeping track.",
	},
} :: { [number]: Plate }

function Story.plateCount(): number
	local count = 0
	for _ in Story.plates do
		count += 1
	end
	return count
end

return Story
