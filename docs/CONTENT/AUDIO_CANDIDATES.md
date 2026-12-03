# Audio candidates (CC0 only), planner 2026-12-02

Nothing here is uploaded or in the game yet. Owner approves, then he uploads in Creator Hub
(Audio > Upload Asset), then the builder pastes the ids into `src/shared/Config/Audio.luau`.
Save each pack's license.txt into `third_party/audio/<pack>/` when downloaded. The game must run silent if any id is empty.

| Need | Pack | License | Notes |
|---|---|---|---|
| Buttons, shop open/close, menu clicks | Kenney "Interface Sounds" (kenney.nl/assets/interface-sounds), 100 OGG files | CC0 | Also on OpenGameArt |
| Sale / cash / confirm blips | Kenney "Interface Sounds" confirmation sounds, or "Digital Audio" | CC0 | |
| Crunch, thud, hook clank, crash | Kenney "Impact Sounds" (130 hits) | CC0 | Pile-up, scrap drop, towing hook |
| Engine loop, tow rumble | Not yet found. Search freesound.org filtered to CC0, vehicle engine loop | CC0 only | Kenney Sci-fi Sounds has engine tags but is sci-fi; probably wrong feel |
| Ambient wind / night | freesound.org CC0 only | CC0 only | Low priority |

## Rules for adding more
- CC0 only. Not "free for non-commercial", not "attribution required".
- Record pack URL and license in `docs/ASSET_POLICY.md` register.
- No music from real songs or sample libraries. Roblox's detector flags look-alikes.

## Round 2 research (planner, 2026-12-02 22:30). License read from each page; still re-check the license line on the page at download time.

### Safe (CC0)
| Need | Source | Notes |
|---|---|---|
| Engine loop | OpenGameArt "racing car engine sound loops" (opengameart.org/content/racing-car-engine-sound-loops), CC0, loops made for a racing game | Best first try; the game drives pitch from speed (Audio.ENGINE) |
| Engine loop, alternate | OpenGameArt "Motor Sound Effect" (opengameart.org/content/motor-sound-effect), CC0, mouth-made loop, author says pitch up/down works for accelerating | Cartoony, may suit the low-poly look |
| Engine start | OpenGameArt "Car engine start 01" by looneybits, CC0 | For entering the truck |
| Cash, chips, stacking | Kenney "Casino Audio" (50 files, CC0, kenney.nl/assets/casino-audio) | Sale and payout sounds |
| Footsteps, foley | Kenney "RPG Audio" (50 files, CC0) | |
| Short stingers | Kenney "Music Jingles" (85 files, CC0) | Tier-up, event start |
| Night ambience | OpenGameArt "Crickets Ambient Noise - loopable", CC0 | |
| Wind/open-air | OpenGameArt "Birds and Wind - Ambient", CC0 | Large files (up to 13.9 MB); take the 1.9 MB one |

### Do NOT use (license not CC0)
- "Car Engine Loop 96kHz" by qubodup: CC-BY / GPL. "Toy Car Motor Loop": CC-BY / CC-BY-SA / GPL.
- "Wind Loop" by AntumDeluge: CC-BY 3.0. "cricket chirping (loopable)" by sinny: CC-BY-SA 4.0.
- Freesound items that are not marked CC0 (many need credit). Freesound needs a login to download.
- Anything from commercial sites (AudioJungle, Splice, TunePocket): licenses are for the buyer, not safe to reupload to Roblox.

## 3D (optional, not needed for launch)
Kenney "Car Kit" (45+ models incl. debris, CC0, v2.0) and "Toy Car Kit" (100+, CC0, low poly) are the only vehicle sets I would consider.
Use them as reference or for decor/wreck pieces after the vetting steps in ASSET_POLICY.md. They are generic cars, not real brands. Our current map and cars are our own parts, so no change is needed.
