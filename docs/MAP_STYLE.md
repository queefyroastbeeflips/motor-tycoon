# Map style guide (map lane)

Owner asked for a map that feels unique, with cool locations, shops and buildings. This is the look we build to.
Planner limits still apply: no new areas, activities or plates (Q17, Q26, Q30). This is a polish pass on what exists.

## The look
- Chunky stylized low poly. Big simple shapes, no tiny greebles that vanish at distance.
- Warm, slightly dirty colors. Nothing pure white or pure black; trim is a lighter or darker version of the wall color.
- Each region owns a small fixed palette (below). A new prop must use its region's colors.
- Wear is color, not parts: rust patches, soot stripes, hazard bands. Never add more than a few parts for wear.
- Every building has a silhouette you can name from far away (chimney, gear, canopy, tower, flag poles).
- Mood comes from lighting and fog. Night lamps stay capped (MapBudget.MAX_POINT_LIGHTS).

## What every shop must have (Westfield)
Cornice, striped awning, framed windows and door, planter, a blade sign on a bracket, and two or three props that say
what it sells. Built by `World/ShopDetail.luau` (decor only, under Map.Props, about 30 parts per shop).

| Shop | Accent | Signature |
| --- | --- | --- |
| Miller's Hardware | brick red | lumber stack, ladder, hanging tools |
| Ironworks Equipment | forge orange | chimney with smoke, gear over the door, steel beams |
| Local Scrap Dealer | hazard yellow | junk heap, tires, corrugated lean-to |
| County Trailer Sales | trailer blue | pennant string, display trailer |
| Westfield Motors | showroom red/blue | glass band, flag poles, display plinth |

## Region palettes
| Region | Wall / ground | Accent | Mood |
| --- | --- | --- | --- |
| Westfield | brick tan, concrete gray | shop accents above | busy daytime street |
| Ironworks | steel gray, soot | forge orange | heavy, smoky |
| Pine Ridge | pine green, bark brown | warm wood | quiet, cool shade |
| Lake Rust | rust brown, water teal | pale yellow | tired, wet |
| Frontier areas | each keeps its own (quarry buff, slag black, Dustbowl tan, Bogwater green-brown, Whiteout white-blue) | one accent each | closed until the frontier opens |

## Rules for new decor
- Decor is `Kit.decor` or `Props.part` defaults: no collision, no query, no shadow.
- Stay inside MapBudget (30000 parts, 1500 per chunk, 40 lights) and keep MapAudit ALL PASS.
- Keep clear of roads, the TownSpine (x 7..17), hubs and yards. Props go on the side away from the road.
- Real text only on signs that matter (shop names, gate signs). Blade signs use one short word.
- Do not edit the build lane's gray-box hubs (WorldService). Dress them from map-lane files.
