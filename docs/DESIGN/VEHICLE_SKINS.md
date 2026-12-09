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
every vehicle that has a mesh.

| Rarity | Example skins | Odds (test) |
|---|---|---|
| Common | Sandstorm, Matte Olive, Primer Grey, Barn Red | 55% |
| Uncommon | Candy Apple, Ocean Teal, Safety Orange with hazard stripe | 28% |
| Rare | Racing Stripe pack (white, gold), Two-tone roof, Guild livery | 12% |
| Epic | Chrome, Pearl with colour shift, Night Wreck (dark with amber glow lights) | 4% |
| Legendary | Gold Hubcap edition (gold paint, gold wheels), Neon Ghost (rarity-glow trim) | 1% |

Rare and up show their rarity colour glow on the garage preview, as everything rare in the game does (bible section 10).

## Build order
1. Art lane: skin recipe data in Config (colour, stripe colour, light colour, finish) and the preview in the garage.
2. Build lane: Vehicle crate behind the existing `rolls` flag, reusing the Paint crate screen and odds panel.
3. Later: skins tradeable on the auction house, seasonal skins, Guild liveries.
