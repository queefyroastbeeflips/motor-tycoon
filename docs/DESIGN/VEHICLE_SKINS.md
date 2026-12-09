# Vehicle skins and the Vehicle crate (planner draft, 2026-12-08, from Parker: "gambling for skins and rare skins for vehicles")

Already decided in ROLLS_AUCTION_PREMIUM.md: rolls exist, with Gold Bolts, odds shown, pity, PolicyService checks. The
"Vehicle" crate was marked "to design". This is that design. Cosmetics only, never stats (bible section 11, 14.3).

## Rules that keep it legal and fair (Roblox paid random item policy)
- Every outcome and its percentage is shown before the roll, and adds up to 100.
- Players where ArePaidRandomItemsRestricted is true (or the check fails) cannot roll. They can still earn skins another
  way: season pass, Codex milestones, story rewards.
- Every roll gives something. A duplicate turns into scrap credit toward the next Epic skin (or tradeable once the auction house is on).
- A pity counter guarantees a Rare or better in 10 rolls and an Epic or better in 30, written next to the odds.
- Skins never change speed, cargo or tow rating. No skin is the only way to reach content.
- Nothing is sold until Parker creates the products and approves prices. Test values only.

## What a skin is
A skin = a paint finish plus an optional livery stripe, wheel colour and light colour on one vehicle model. It uses the
parts the meshes already have: Body paint, Stripe, LampF, LampR, Trim. No new geometry is needed, so one skin works on
every vehicle that has a mesh. Config/Paint.luau already holds the colour list (new entries go at the END, saved keys
depend on the order); a skin recipe adds finish, stripe, wheel and light colours on top of a paint colour.

## The ladder
| Group | How you get it | Skins |
|---|---|---|
| **Base skins** | free, pick any at the garage, any time | Fire Red, Ocean Blue, Forest Green, Sun Yellow, Midnight, Pearl White (all already built in Paint) |
| **Earned skins** | play, never paid | Rush Orange (Scrap Rush), Daily Teal (day 3 streak), Tailfin Pink (secret), Collector Gold (10 Codex entries), later one per region and story chapter |
| **Crate skins** | Vehicle crate (Gold Bolts, odds shown) | the table below |
| **Insanely rare** | crate only, tiny odds, pity does not reach them | the Mythic table below |

### Crate odds (test values, all shown before rolling)
| Rarity | Example skins | Odds |
|---|---|---|
| Common | Sandstorm, Matte Olive, Primer Grey, Barn Red | 54.0% |
| Uncommon | Candy Apple, Ocean Teal, Safety Orange with hazard stripe | 28.0% |
| Rare | Racing Stripe pack (white, gold), Two-tone roof, Guild livery | 12.0% |
| Epic | Chrome, Pearl with colour shift, Night Wreck (dark with amber glow lights) | 4.0% |
| Legendary | Gold Hubcap edition (gold paint, gold wheels), Neon Ghost (rarity-glow trim) | 1.5% |
| Mythic | see below | 0.5% in total |

### Mythic: the insanely rare ones (0.5% of rolls all together, each about 0.1%)
| Skin | Look |
|---|---|
| Solid Gold | polished gold body, gold wheels, warm glow, a sparkle when you drive |
| Aurora | slow colour shift across the body from green to violet, glowing stripe |
| Black Hole | matte black, purple edge glow, headlights swirl |
| Lava Flow | dark rock body with orange cracks that glow, ember trail from the exhaust |
| Galaxy | deep blue with star specks and a faint twinkle |
| Glass Ghost | see-through body, glowing outline and wheels (cosmetic only, still solid to hit) |
Plus **Founder's Edition**: never in a crate, only for players who were there at launch. It never comes back.
Mythic skins get a server-wide toast when rolled, a bigger celebration for the roller, and a spot on the Codex.
Pity: Rare or better by roll 10, Epic or better by roll 30. There is no pity for Mythic (the odds are shown plainly).

### Fair-play notes
- Duplicates become Skin Scrap. Enough Scrap buys a chosen Epic skin, never a Legendary or Mythic.
- A skin you own is yours forever. Nothing is removed by an update.
- Every skin has a plain, safe fallback: if a finish effect cannot load, the body shows the plain paint colour.

## Build order
1. Art lane: skin recipe data in Config (colour, stripe colour, light colour, finish) and the preview in the garage.
2. Build lane: Vehicle crate behind the existing `rolls` flag, reusing the Paint crate screen and odds panel.
3. Later: skins tradeable on the auction house, seasonal skins, Guild liveries.

## Preview
`docs/CONTENT/art/skin_preview.jpg` shows ten of these skins on one car (made by `tools/art/skin_preview.py`). It is a concept render: gold and chrome look flatter than they will in game, because Roblox has its own lighting and no mirror reflections. The glow stripes (Aurora, Black Hole, Lava Flow, Galaxy) are the part to build as Neon in game.
