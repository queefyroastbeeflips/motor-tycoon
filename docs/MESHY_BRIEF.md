# Motor Tycoon: the full Meshy build list

Meshy has no memory of the game. Every generation needs the STYLE BLOCK first, then one item below. Items are numbered so exports can be named and tracked.

Source docs: GAME_BIBLE, WORLD_LAYOUT, MAP_STYLE, MAP_FUN_PLAN, MAP_STORY, ZONES_AND_PROCESSING.

## 0. Rules for every generation
- One object per generation. No ground plane, no people, no text on signs (signs get real text in game), no logos, no real brands.
- Settings: Text to 3D, low-poly ON, PBR OFF if possible, flat matte colours. Transparent or plain background. Export GLB or FBX plus the texture PNG.
- Image to 3D works better for hero buildings: upload a picture from docs/CONTENT/art/concepts/ and add the item text.
- File name: the item ID and name, for example `W01_WestfieldMotors.glb`. Send them back in a zip and they get imported in ID order.
- Scale: a player is about 5 studs tall. A door is 4 wide by 7 tall. Sizes below are width x depth x height in studs. Meshy does not know studs, so resize in Studio.
- Triangle budget is per object. Phones come first (whole map under 30,000 parts), so stay under the number given.
- Colour is the wear: rust patches, soot, hazard stripes, faded paint. No tiny greebles, nothing that vanishes at distance.
- Every building needs a silhouette you can name from far away (chimney, gear, tower, canopy, flag poles).

## 1. STYLE BLOCK (paste first, every time)
Chunky stylized low-poly game asset for a Roblox junkyard tycoon. Big simple shapes, thick walls, flat matte colours with soft hand-painted shading, warm slightly dirty palette, no pure white or pure black. Wear is colour only: rust patches, soot stripes, hazard bands, no tiny greebles. Strong silhouette you can name from far away. Single object, centred, neutral background, no ground plane, no text, no logos, no real brands.

## 2. Region palettes (add the region colours to the item text)
| Region | Walls and ground | Accent | Mood |
|---|---|---|---|
| Westfield | brick tan, concrete grey | per shop | busy sunny street |
| Open Country | straw yellow, fresh green | white fence, red barn | calm, safe |
| Ironworks | steel grey, soot | forge orange | heavy, smoky |
| Pine Ridge | pine green, bark brown | warm wood | quiet, cool shade |
| Lake Rust | rust brown, water teal | pale yellow | tired, wet |
| Speedway and Stunt Park | tarmac grey | red, white, yellow race colours | loud, fun |
| Quarry | buff stone | hazard yellow | dusty |
| Old Smokey | slag black, ember red | glowing orange | hot, smoky |
| Dustbowl | tan sand, red canyon | faded neon pink and teal | dry, abandoned |
| Bogwater | green-brown, black water | firefly yellow | damp, creepy |
| Whiteout Valley | white-blue snow | warm lodge wood, lantern yellow | cold, quiet |

## 3. What Meshy should NOT make
- Cars, trucks, tow truck, forklift, trailers, wrecks: built in Blender to fit seats, wheels and the garage.
- Terrain, water, roads, ground, mud, trees base (Roblox terrain and parts do these).
- Existing kit (already in the game): oil drums, billboard, cable drum, cones, shipping container, crane mast and magnet, crates, crushed cube, engine hoist, fence, fuel pump, jerry can, jersey barrier, pallet, pipe stack, scrap bin, scrap heap, shack, road sign post, street lamp, tool chest, tyre pile and stack, water tank, workbench, wreck shells, car parts (door, engine, hood, rim, seat, tyre, brake, glass). Meshy can make nicer versions of these later, but they are not needed.
- UI icons for crates, parts, paint and the gold bolt are done (first batch).

---

## 4. WESTFIELD (spawn town, busy sunny street) [launch, priority 1]
Every shop has: cornice along the roofline, striped awning, framed windows and door, a blade sign bracket, a planter, and 2 or 3 props that say what it sells.

- **W01 Westfield Motors** (46x34x26, 7k tris): car showroom, wide glass band along the front, red and blue trim, three flag poles on the roof, a display plinth by the door.
- **W02 Westfield Auto Parts** (40x30x22, 6k tris): tan brick shop, striped awning, wheel and tyre stack at the door, parts shelves visible in the window, a hanging exhaust pipe.
- **W03 Miller's Hardware** (40x30x22, 6k tris): brick red, lumber stack leaning on the wall, ladder, hanging tools on hooks, nail kegs by the door.
- **W04 County Trailer Sales** (50x34x20, 6k tris): trailer blue trim, string of pennant flags across the roof, one display trailer parked in front (simple blocky, not a vehicle model).
- **W05 Westfield Fuel** (44x30x20, 5k tris): small gas station with a flat canopy on two pillars, two pump islands, a tall price pole with no text, a tiny kiosk.
- **W06 Dave's Garage** (44x32x22, 6k tris): two-bay garage, roll-up doors halfway open, tyre stack, oil drums, a sign bracket, a cellar hatch door on the side (basement secret).
- **W07 Custom Works** (44x32x22, 6k tris): paint and body shop, spray booth bay, bright coloured stripe panels on the wall, a rack of paint cans by the door.
- **W08 Property Office** (30x24x18, 4k tris): small plain office with porch, a bench and a plant pot, a rental-key board in the window.
- **W09 Local Scrap Dealer** (40x30x20, 6k tris): hazard yellow trim, huge junk heap beside it, tyres, corrugated lean-to roof, a hand-cranked weigh scale at the front, a sell pad area marked by stripes.
- **W10 Ironworks Equipment shop** (44x32x28, 7k tris): forge orange accents, chimney puffing smoke, big gear over the door, steel beams stacked outside, a small anvil.
- **W11 Town Hall and Guild Board** (50x36x30, 8k tris): old brick hall with a clock tower, wide steps, a covered notice board on the front lawn.
- **W12 Town Square fountain** (20x20x14, 3k tris): round stone fountain with a rusty gear sculpture in the middle.
- **W13 Park bench** (6x2.5x3, 300 tris) and **W14 picnic table** (7x5x3, 400 tris): chunky wood and metal.
- **W15 Neon sign blade** (4x1x6, 400 tris): blank blade sign on a bracket, glowing tube border (text added in game). Make 3 colour variants.
- **W16 Car meet pad and trophy podium** (14x14x3, 1k tris): round raised pad with a three-step trophy podium.
- **W17 Leaderboard board** (14x2x10, 1.5k tris): big wooden board on two posts with a small roof, plain face for text.
- **W18 Train station** (46x16x18, 6k tris): small brick platform building with a canopy and a clock.
- **W19 Freight train** (locomotive 30x8x12, boxcar 28x8x11, flatcar 28x8x4, tanker 28x8x11; 2k tris each): chunky retro train cars, coupling blocks at both ends.
- **W20 Railroad crossing gate** (14x2x8, 600 tris): striped arm, two flashing lights, a crossbuck without text.
- **W21 Drive-in sign** (16x2x28, 1.5k tris): tall retro tower sign with a big blank panel and bulb border.
- **W22 Westfield town clock** (6x6x24, 800 tris): street clock on a thin iron pole.
- **W23 Mailbox** (2x2x4, 150 tris), **W24 trash can** (3x3x4, 200 tris), **W25 fire hydrant** (2x2x3, 200 tris).
- **W26 Wooden power pole** (3x3x30, 400 tris) with a cross arm and two insulators.

### Player yard (every player gets one; must look like theirs from 50 studs)
- **Y01 Yard gate and name sign** (22x3x14, 2k tris): wide metal gate with a big plain sign board above for the player's name.
- **Y02 Yard storage shed** (14x12x10, 2k tris): corrugated shed with a lean-to, big door, shelves inside.
- **Y03 Yard Office** (16x12x10, 2.5k tris): tiny office with an "open" window and a mail slot, for hiring the Yard Crew.
- **Y04 Dismantle Bay** (22x16x12, 3k tris): open steel bay with a gantry hoist, a pit, a tool rack and hazard stripes.
- **Y05 Showroom wall shelf** (14x3x10, 1.5k tris): four-shelf glass cabinet for rare finds, warm light.
- **Y06 Trophy pad** (4x4x1, 300 tris), **Y07 trophy wall** (12x1x8, 800 tris).
- **Y08 Sorting Conveyor** (16x5x5, 2k tris): long belt, two side rails, hopper at one end, rollers; moving arrows painted on the belt.
- **Y09 Metal Press** (10x8x10, 2.5k tris): tall hydraulic press with a piston, yellow frame, a bundle tray.
- **Y10 Shredder** (10x8x9, 2.5k tris): hopper on top with visible teeth, steel drum, output chute.
- **Y11 Smelter** (12x12x16, 3.5k tris): brick furnace with a glowing mouth, small chimney, tapping spout.
- **Y12 Crusher** (14x10x12, 3k tris): wreck crusher with heavy jaw plates and hazard stripes.
- **Y13 Restoration Bench** (12x6x6, 2k tris): workbench with a vice, spray gun on a hook, paint cans, a car door clamped in a frame.
- **Y14 Sell Pad** (12x12x1, 800 tris): raised stripe-bordered platform with a coin symbol.
- **Y15 Yard Cart** (8x4x4, 1k tris): hand cart or small garden-tractor trailer, big wheels.
- **Y16 Yard building pieces (Update 2, up to 400 per plot)**: wall segment, corner, door frame, window wall, floor tile, ramp, roof, fence, gate, small sign board, shelf (about 200 to 400 tris each; these are better as plain Roblox parts, do these last).
- **Y17 Starter field appliances** (4x4x6 each, 400 tris): fridge, washing machine, cooker, microwave, TV, water heater, bathtub. Rusty, dented, doors hanging.

---

## 5. OPEN COUNTRY (safe first drive between towns) [launch, priority 1]
- **O01 Farmhouse** (34x26x22, 4k tris): white wooden farmhouse with a porch and red roof.
- **O02 Red barn** (40x32x28, 4k tris): classic red barn with white X doors and a hayloft. (Also the Pine Ridge barn secret, make 2 weathered variants.)
- **O03 Grain silo** (12x12x34, 1.5k tris): tall corrugated silo with a ladder and a cone cap.
- **O04 Windmill** (10x10x32, 2k tris): farm water pump windmill with separate blades.
- **O05 Roadside diner** (36x20x16, 4k tris): retro diner with a rooftop sign frame, striped awning and a gravel lot sign.
- **O06 Rest stop shelter** (16x10x10, 1.5k tris): roofed picnic shelter, two tables, a bin.
- **O07 Scarecrow** (4x4x8, 500 tris), **O08 hay bale** (5x5x4, 250 tris), **O09 round hay bale** (6x6x6, 250 tris).
- **O10 Roadside billboard variants**: leave the existing one, add a wooden hand-painted one (20x2x12, 800 tris).
- **O11 Crop rows** (20x20x3, 500 tris) in a repeatable block, **O12 haystack** (8x8x8, 300 tris), **O13 tractor-less hayrick wagon** (10x5x5, 600 tris).
- **O14 Bus stop shelter** (10x5x9, 800 tris).

---

## 6. IRONWORKS DISTRICT (smoky, steel grey, forge orange) [launch, priority 1]
- **I01 Gate arch** (40x6x24, 3k tris): big steel arch spanning a road, two stout pillars, a plain header board for the sign.
- **I02 Gate house** (10x10x10, 1.5k tris): guard booth with a big window and a boom barrier (separate arm).
- **I03 Warehouse** (90x64x34, 6k tris): wide steel shed, three roller doors, a raised loading dock with rubber bumpers, a plain sign board above each door. Make 2 colour variants.
- **I04 Foundry** (140x110x40, 9k tris): dark brick factory, glowing furnace openings along one wall, two tall smokestacks, pipework on the roof.
- **I05 Smokestack** (10x10x60, 1.2k tris): red and white banded chimney with an open top.
- **I06 Industrial Materials Buyer office** (40x30x16, 3.5k tris): concrete office with a loading window, a weigh scale outside.
- **I07 Scrapyard gantry crane** (30x10x28, 3k tris): yellow gantry crane with a magnet on a cable (magnet exists, make the frame).
- **I08 Site shed** (14x10x10, 1.5k tris): corrugated hut with a small window and a stove pipe.
- **I09 Locked scrapyard gate** (30x2x14, 1.5k tris): wide double gate with a big padlock and a tier sign board.
- **I10 Container stack** (60x30x24, 3k tris): block of 18 shipping containers, some stacked two high, mixed worn colours.
- **I11 Weigh bridge** (30x12x6, 1.5k tris): truck scale platform with a tiny office.
- **I12 Conveyor belt section** (20x4x5, 1.5k tris): angled steel belt with side rails and legs (animate in game).
- **I13 Industrial lab** (36x28x20, 4k tris): the Codex curator's lab, brick with a glass roof section and a sample shelf. (Dr. Hattie Bloom)
- **I14 Locked depot** (40x30x18, 3.5k tris): back-dock depot with a big sliding gate and a keypad box (the vintage tow truck secret).
- **I15 Industrial lamp post** (3x3x18, 600 tris): double-arm pole.
- **I16 Pipe bridge** (50x4x14, 2.5k tris): pipes crossing between buildings on steel legs.
- **I17 Fuel tank farm** (30x30x16, 2.5k tris): three round storage tanks with ladders and a catwalk.
- **I18 Scrap Exchange** (60x40x28, 7k tris): big exchange hall with a grand iron door, the vault is the basement. Heavy, stern, with a clock above the entry.
- **I19 Vault door** (10x3x10, 1.2k tris): round bank vault door with a big wheel, set into a wall frame.

---

## 7. PINE RIDGE (quiet, cool forest) [launch, priority 1]
- **P01 Sawmill** (24x24x20, 4k tris): wooden mill with a big door, log ramp, saw blade on a rail, stacked planks. (Pine Ridge Lumber)
- **P02 Log pile** (12x8x6, 600 tris) and **P03 stacked planks** (10x4x5, 400 tris).
- **P04 Fire lookout tower** (10x10x36, 2.5k tris): tall wooden legs with cross braces, a cabin on top with a railing, a ladder or stairs you can climb.
- **P05 Lumber camp cabin** (18x14x12, 2.5k tris): rough log cabin with a stove pipe.
- **P06 Abandoned garage** (28x20x14, 2.5k tris): weathered shed garage, sagging roof, one door missing, one hanging; make 3 variants.
- **P07 Burnt barn** (26x22x18, 3k tris): three charred walls and a collapsed roof, scorched look.
- **P08 Red barn with water tower** (see O02, plus **P08 barn water tower** 12x12x28, 1.5k tris): the distinctive water tower shown in the old photograph.
- **P09 Merchant stall** (14x10x8, 1.5k tris): ring of rocks, stump counter, crates, a lantern on a pole. (Hidden merchant clearing)
- **P10 Hunter's cabin** (16x12x10, 2k tris), **P11 campsite** (tent 8x8x6, 500 tris; firepit ring 5x5x1, 300 tris).
- **P12 Rusted pickup wreck** (static decor only, 14x7x7, 1.5k tris): overgrown, sunken tyres.
- **P13 Pine trees** (6x6x24, 500 tris; snow-capped variant for Whiteout): 3 variants. Only if the current simple trees look poor.
- **P14 Deer** (6x3x5, 500 tris): chunky low-poly deer for the dawn crossing.
- **P15 Entrance sign frame** (24x2x10, 800 tris): wooden gate with two posts and a plain board.

---

## 8. LAKE RUST (tired, wet, rust brown and teal) [launch, priority 1]
- **L01 Pier** (50x8x6, 2k tris): wooden pier on pilings, a few boards missing.
- **L02 Boathouse shop** (28x18x14, 3k tris): weathered boathouse with a front porch and hanging nets.
- **L03 Lighthouse** (12x12x44, 2.5k tris): rusty striped tower with a lamp room and a gallery rail.
- **L04 Island shack** (14x12x10, 1.5k tris): lone tilted shack.
- **L05 Rowboat** (10x4x3, 500 tris), **L06 ferry platform with railing** (30x14x5, 1.5k tris).
- **L07 Reeds clump** (6x6x6, 200 tris), **L08 fishing hut** (10x8x9, 1k tris), **L09 buoy** (3x3x5, 200 tris).
- **L10 Captain Reed's ferry booth** (8x6x8, 1k tris).

---

## 9. SALVAGE SPEEDWAY and STUNT PARK (pure fun) [launch, priority 1]
- **S01 Grandstand** (60x14x16, 4k tris): tiered seats under a roof, pennants.
- **S02 Start/finish arch** (30x4x16, 1.5k tris): wide arch with a chequered band (no text).
- **S03 Checkpoint arch** (22x3x14, 1k tris): simple arch, 3 colour variants.
- **S04 Pit garage row** (50x14x10, 3k tris): four open pit bays with tyre racks.
- **S05 Tyre wall segment** (10x3x4, 600 tris): stacked painted tyres, red and white.
- **S06 Announcer booth** (12x10x14, 1.5k tris): raised booth with a window and loudspeakers.
- **S07 Winner podium** (14x6x6, 600 tris).
- **S08 Half pipe / quarter pipe** (30x14x12, 2k tris), **S09 Big One launch ramp** (30x14x16, 1.5k tris), **S10 trampoline pad** (14x14x1, 400 tris), **S11 landing pad** (30x30x2, 500 tris). Roblox parts may do these better.
- **S12 Bleachers small** (20x6x6, 1k tris), **S13 flag pole with pennant** (2x2x20, 300 tris).

---

## 10. CRUSHER QUARRY (buff stone, hazard yellow) [Update 1, priority 2]
- **Q01 Crusher plant** (60x40x36, 7k tris): big grey plant, two stacks, a conveyor leading in, a control cabin on stilts.
- **Q02 Conveyor tower** (40x8x30, 3k tris): angled steel conveyor on a tower.
- **Q03 Weigh bridge** (see I11, quarry colours).
- **Q04 Blast siren tower** (6x6x22, 800 tris): pole with a big horn.
- **Q05 Ore cart on rails** (8x4x4, 600 tris), **Q06 rail track piece** (10x5x1, 300 tris).
- **Q07 Foreman Hollis hut** (14x10x10, 1.5k tris), **Q08 dynamite shed** (8x8x7, 800 tris, hazard stripes).
- **Q09 Quarry toll bridge** (plank bridge across the pit, 6x60x6, 2k tris): narrow wood and steel bridge with rope rails and a toll gate.
- **Q10 Rock chunk** (6x6x6, 300 tris) in 4 shapes, **Q11 big boulder** (12x10x10, 400 tris).
- **Q12 Engine block pile** (8x8x4, 800 tris): heavy iron blocks.

---

## 11. OLD SMOKEY and the RUSTY MILE TOLL BRIDGE (slag black, ember glow) [Update 2, priority 3]
- **K01 Smelter shack** (14x12x12, 2k tris): Cinder Pete's black-sooted shack at the mountain foot, a campfire barrel out front.
- **K02 Smelter plant** (50x36x30, 6k tris): tall furnace building with chimneys and glowing slag chutes.
- **K03 Tunnel mouth** (24x10x16, 2k tris): reinforced mine tunnel entrance with timber supports and a warning light.
- **K04 Molten Foundry catwalk piece** (20x6x4, 800 tris), **K05 slag mold** (4x4x3, 300 tris), **K06 slag channel piece** (12x6x2, 300 tris, glowing).
- **K07 Summit lookout deck** (20x20x6, 1.5k tris), **K08 telescope** (3x3x6, 300 tris).
- **K09 Eruption siren** (5x5x16, 700 tris), **K10 volcano warning sign** (4x1x7, 300 tris, hazard triangle, no text).
- **K11 Toll booth** (10x8x10, 1.5k tris): small booth with a boom gate arm and a window (Gus Penny).
- **K12 Truck scale** (24x10x2, 800 tris), **K13 steel bridge section** (40x20x14, 3k tris): long steel truss bridge, repeatable.
- **K14 Jump ramps** (30x14x12, 1k tris) matching the Jump route.

---

## 12. DUSTBOWL (tan sand, faded neon) [Season 1, priority 4]
- **D01 Ghost town facades** (30x12x20 each, 3k tris, 5 variants): saloon, general store, bank, barber, jail; weathered wood, broken windows.
- **D02 Saloon-style garage** (36x24x20, 4k tris): the Dustbowl garage.
- **D03 Dry water tower** (12x12x30, 1.5k tris).
- **D04 Drive-in screen** (50x4x34, 3k tris): giant blank screen on a frame, glowing edge.
- **D05 Wind turbine** (8x8x44, 1.2k tris): tall tower with separate blades for rotation.
- **D06 Motel with buried sign** (44x16x14, 4k tris): L-shaped motel, a huge sign half buried in sand. **D07 motel neon letters** (3 lost letters, 2x1x3 each, 300 tris).
- **D08 Rock arch** (24x12x18, 2k tris), **D09 canyon rock stack** (10x10x24, 1k tris).
- **D10 Cow skull** (4x3x2, 200 tris), **D11 tumbleweed** (4x4x4, 200 tris), **D12 cactus** (4x4x10, 250 tris).

---

## 13. BOGWATER (green-brown, black water) [Season 2, priority 5]
- **B01 Boardwalk piece** (12x6x4, 400 tris, straight, corner, T-piece, end).
- **B02 Rotting houseboat** (24x10x12, 2.5k tris).
- **B03 Granny Mire's hut on stilts** (14x12x14, 2k tris).
- **B04 Dead tree** (8x8x22, 500 tris), 3 variants. **B05 lantern post** (2x2x10, 300 tris).
- **B06 Stilt shack** (10x10x12, 1.5k tris), **B07 fallen log** (14x3x3, 200 tris), **B08 lily pad cluster** (6x6x1, 150 tris).

---

## 14. WHITEOUT VALLEY (white-blue, lantern yellow) [Season 2, priority 5]
- **V01 Ski lodge** (50x34x28, 7k tris): big wooden A-frame lodge with a stone chimney, lantern lights, a terrace.
- **V02 Cable car pylon** (6x6x32, 800 tris) and **V03 gondola cabin** (6x4x5, 600 tris).
- **V04 Frost Gate** (30x4x20, 3k tris): huge iron gate with a frozen lock and icicles.
- **V05 Hot spring pool** (14x14x2, 600 tris) with campfire spot (5x5x1, 300 tris).
- **V06 Snow plow** (static decor, 20x9x9, 2.5k tris), **V07 ice shack** (8x8x8, 800 tris).
- **V08 Snow-capped pine** (see P13), **V09 snow pile** (10x8x4, 250 tris), **V10 icicle edge strip** (20x1x2, 300 tris).
- **V11 Snowbound Merchant stall** (12x8x8, 1.5k tris), inside the lodge.

---

## 15. STORY AND COLLECTIBLE PROPS (small, readable, glow when needed)
- **T01 Master Ledger** (2.5x3.5x0.6, 400 tris): thick old book with a brass clasp.
- **T02 Ledger page** (1.5x2x0.1, 80 tris), 5 variants (torn edges).
- **T03 Guild licence plate** (2x1x0.2, 100 tris): metal plate, generic empty (numbers added as decal). 40 get different tints.
- **T04 Brass scale weights** (1x1x1.2, 150 tris), 3 sizes.
- **T05 Boat bell** (2x2x2.5, 250 tris), **T06 radio speaker** (2x1.5x2.5, 300 tris), **T07 frost key** (1x0.3x2, 150 tris, glowing blue), **T08 rusty key** (1x0.3x2, 150 tris), **T09 old photograph** (2x0.1x1.5, 60 tris).
- **T10 blueprint page** (2x0.1x3, 60 tris), **T11 trophy cup** (silver, gold, mythic glowing; 2x2x3, 300 tris each).
- **T12 Guild banner** (3x0.3x6, 300 tris), **T13 plate frame** (2.2x0.3x1.2, 150 tris).
- **T14 motel neon letter** (see D07), **T15 crate of slag molds** (3x3x2, 300 tris).

## 16. EVENT AND TRAVELLING PROPS
- **E01 Traveling Merchant wagon** (14x7x10, 2k tris): horse-less wooden wagon with a striped canopy and hanging goods, built to look inviting. (Vesper Quill)
- **E02 Hot air balloon** (10x10x16, 1.5k tris): patchwork balloon with a basket, for the sky-surprise rule.
- **E03 Convoy flare and warning triangle** (1.5x1.5x3, 150 tris) for the Abandoned Convoy marker.

## 17. TOOLS AND HAND ITEMS (for the Tool ladder and shop)
- **A01 Cutting torch** (3x0.8x1.2, 350 tris): first upgrade. **A02 angle grinder**, **A03 crowbar**, **A04 wrench**, **A05 hammer**, **A06 impact gun**, **A07 jack stand**, **A08 tow hook and chain** (400 tris each).
- **A09 welding mask** (1.5x1.5x2, 250 tris), **A10 hard hat** (1.5x1.5x1, 200 tris), **A11 hi-vis vest** (for Yard Crew uniforms).

---

## 18. Order of work (do in this order)
1. Westfield shops W01 to W10 (players spawn here).
2. Yard machines Y08 to Y14, yard shell Y01 to Y05.
3. Ironworks I01 to I06, I10, I13.
4. Pine Ridge P01 to P09.
5. Open Country O01 to O06.
6. Lake Rust L01 to L04, Speedway S01 to S06.
7. Props and story items T01 to T04, E01.
8. Quarry, Old Smokey, then Dustbowl, Bogwater, Whiteout when those regions are close.

## 19. What to send back
A zip per region, files named with the item ID. Include the texture PNG next to each model. I import them in the order above and track them in docs/CONTENT/MESH_MANIFEST.md. Nothing is uploaded to Roblox until the owner imports it in Studio.
