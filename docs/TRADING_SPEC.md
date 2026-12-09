# TRADING SPEC (player to player)

Status: BUILT 2026-12-09, flag `trading` OFF (Config/Trade, TradeService, TradeLocks, TradeUi.client, tests test_trade and
test_trade_service). Not tested with two real players in Studio. Decided by Parker: NO COINS IN TRADES (items and parts only).

Built notes (where the code differs from, or fills in, the text below):
- Vehicles are `unlocks["owned_<id>"]` today: there is no per-vehicle record (installed parts, paint and plates belong to the
  player), no garage slot limit, no mileage or wear. A vehicle trade moves the ownership flag and clears the giver's pick;
  the same code will carry a real record once one exists. The starter pickup is bound. The Robux 7 day hold reads
  `data.trade.acquired[vehicleId]`, which the shop must set when a vehicle is bought with Robux (no such vehicle exists yet).
- Skins that can move: Rush Orange (`rush_orange`) and Daily Teal (`daily_tint`). Launch Silver stays bound; Collector Gold
  needs Codex entries; Tailfin Pink shares its flag with a Codex entry, so it is left out (trading it would unfinish the Codex).
- Parts need an id: stash parts get the same `u` id the auction house gives them. `bound = true` on an item or part blocks it.
- Both players must be past the tutorial (`reach_tier1`) and the 1 hour play gate, so a gift between two such players is allowed.
  Play time is counted by TradeService (60 s ticks) while the flag is on, so it starts at 0 when trading is first turned on.
- The `allowTrades` setting exists but is hidden (`shown = false`) until trading turns on: flip it in Config/Settings then.
- Remotes added beyond the spec: TradeReply (accept or decline an invite), TradeInvite and TradeState (server to client).
- The log is in memory (TradeService.log, last 200, plus a warn line); there are no coins to log. A persistent moderation log needs
  a decision on where it lives.
- Not built: the 3D preview of an offered vehicle (vehicles are built from code, there is no stand-alone model), plinth
  display service, and the plaza itself (spec below).
- Cancel on "vehicle teleport" is covered by the 60 stud rule and death; there is no separate teleport hook.
- A swap writes two saves. The move is one synchronous step; a crash between the two saves can leave one side saved and the
  other not (the same small window the auction house has).

## Goal
Two players in the same server swap items, parts, paint skins and whole vehicles directly. Coins can never be traded, offered or attached. It must be impossible to dupe or scam by timing.

## Reuse, do not duplicate
- Items.add / data.items (cap 200) and PartEntry ids (own `h` sale history, v13) are the things traded.
- Auction escrow pattern: items leave the owner's inventory into escrow, never copied.
- No money moves in a trade, so no Ledger kind is added. The server rejects any offer that carries a coins field. To sell for coins, players use the auction house (flag `auction`).
- Remotes.NAMES, RateLimit.LIMITS and a docs/REMOTES.md row for every remote. Flag in Flags.luau.

## Flow
1. A sends TradeRequest(targetUserId). Server checks: both in server, within 40 studs, neither in a trade, neither on cooldown, both past tutorial, flag on. B gets a toast with Accept/Decline (30 s expiry).
2. On accept the server opens a Session {a, b, offerA, offerB, lockedA, lockedB, confirmA, confirmB, version}.
3. TradeOffer(sessionId, items[]): server validates ownership of every id, no duplicates, max 8 entries per side (item, part, skin or vehicle). Unknown fields are ignored. Any change to an offer resets both locks and confirms and bumps `version`.
4. TradeLock then TradeConfirm: each side must confirm the same `version`. Minimum 3 s between a change and confirm being allowed (stops last-second swaps).
5. Commit, one synchronous server step with no yields: re-validate everything, check both inventories have space, move items, save both players. If anything fails, nothing moves and both get a toast.
6. Cancel on: either leaves, distance > 60, death or vehicle teleport, server shutdown, 120 s idle. Nothing is ever held outside the session, so a crash loses nothing (items stay in the owner's data until commit).

## Anti-exploit rules
- Server owns the session; the client sends ids only, never values or names.
- Offered items are flagged `locked` while offered: cannot be sold, auctioned, installed or salvaged. Cleared on cancel or commit.
- Anti alt-feeding: since coins are out, cap value instead: at most 20 trades per day per player, and a trade is refused if one side offers nothing (no pure gifts to fresh accounts) unless both accounts pass the playtime gate.
- Account age and playtime gate (proposed: 1 hour played) so fresh alts cannot receive.
- Starter and quest-bound items (`bound = true`) cannot be traded.
- Rare wreck and event items tradeable, but each trade is logged (both ids, items, coins, time) for moderation.
- Rate limits: TradeRequest 0.5/s burst 2; TradeOffer 4/s burst 8; Lock/Confirm/Cancel 2/s burst 4.
- Block list: a player can set `allowTrades` in Settings (off = invisible to requests).

## Vehicles and skins (decided: tradeable)
Vehicles
- A vehicle trades as its whole save record: model, installed parts, paint, plates, mileage, wear. Parts inside it go with it.
- It is despawned from the world when offered and frozen (`locked`) like any item. On commit the record moves between garages in the same synchronous step; the world model is respawned for the new owner only on their request.
- A player can never trade away their last vehicle, and the free starter vehicle is bound (cannot be traded).
- The receiver needs a free garage slot. The commit fails cleanly if not.
- Vehicles bought with Robux or a limited promo are tradeable only after a 7 day hold (stops chargeback abuse). Flag the record `acquired` with a timestamp.
- Trade-back cooldown: a traded vehicle or skin cannot be traded again for 10 minutes, to slow scam chains. Logged with both owners.
Skins
- Paint skins that are earned (codes, discoveries) become tradeable skin items: trading removes the unlock from the giver and gives it to the receiver. A skin applied to a vehicle is removed from it when offered (the vehicle goes back to default paint).
- One owned copy per skin per player: a player who already owns a skin cannot receive a second, the trade is refused with a toast (stops stacking and dupes).
- Code-only skins (for example Launch Silver) stay bound at launch. Decision for Parker: allow later.
Items and parts
- Unchanged: ids, escrow and sale history (`h`) move with the entry.

## Trading scene (map and art lane)
- A Trading Plaza near spawn: open lot with numbered trade pads (2 per pad, a pad shows a floating prompt "Trade"), display plinths where players can park a car to show it off (a plinth just displays, no trade), a notice board and benches.
- Standing on a pad counts as being in range, and the 40 stud range check still applies on the server.
- Plinths: server-side, one car per plinth, shows owner name and vehicle name, auto-despawns when the owner leaves.
- Needs map and art work: plaza layout, pad and plinth models, an icon. Spec for the lane, not a Studio-only job; keep it behind flag `trading`.

## UI
Window with two panels (yours, theirs), tabs for Vehicles, Skins, Parts and Items, a 3D preview of the offered vehicle, Lock and Confirm buttons, a clear yellow "they changed the offer" flash, and a 3 s countdown on Confirm. Gamepad and phone friendly. Prompt on a nearby player: "Trade".

## Tests (harness, no geometry)
Pure module Config/Trade.luau: validateOffer, canCommit, nextState, daily trade cap. Tests: dupe attempt, offer change resets confirms, coins field rejected, full inventory, bound item, over-cap, version mismatch, cancel returns nothing lost, double commit idempotent.

## Decisions
Decided: no coins in trades.
Defaults unless Parker changes them (bold = default):
1. Playtime gate: **1 hour** / none.
2. Daily trade cap: **20 per player** / other.
3. Vehicles and skins tradeable: **YES (decided by Parker)**, with the rules in the next section.
4. Ship in Update 1 behind flag `trading` OFF until the two-account test passes.

## Build order
Trade.luau + tests, then TradeService, remotes and rate limits, REMOTES.md, then the UI, then the two-account Studio test.

## Trading Plaza: map and art lane spec (not built; all of it behind flag `trading`)
Where: an open, flat lot near spawn that the map lane picks (MapAudit must show it clear of roads, props and the spawn pad).
Nothing in it may exist while the flag is off: build it from a World module that returns at once when the flag is off.
Layout (about 90 x 70 studs):
- 6 trade pads in two rows of three, numbered 1 to 6. A pad is a 12 x 12 stud low platform with two standing marks 6 studs
  apart facing each other and a floating "Trade" sign with the number. Tag each pad `TradePad` with attribute `PadNumber`.
  Standing on a pad only means "close enough"; the server still checks 40 studs and everything else.
- 4 display plinths along the back edge, each 16 x 20 studs with a ring light, for parking a car to show it off. Tag `TradePlinth`
  with attribute `PlinthNumber`. A plinth only displays: no trade happens there. The build lane adds the server side later:
  one car per plinth, a billboard with the owner name and vehicle name, and the car is put away when its owner leaves.
- A notice board with the rules in four lines (no coins in trades, up to 8 things a side, 20 trades a day, trades cool down 10
  minutes for vehicles and paints). Tag `TradeNoticeBoard`.
- 6 benches and 4 lamp posts from the existing TownFurniture kit; a gate-free, ramp-free entrance so any vehicle can drive in.
Map lane tasks: pick the lot, build the module, add MapAudit checks (pads and plinths exist, numbers 1 to 6 and 1 to 4, no overlap,
flat ground), add the plaza to the minimap and the region label list, keep the part budget (Config/MapBudget).
Art lane tasks: pad model with number sign, plinth with ring light, notice board, a 150 x 150 "Trade" icon, and a handshake
badge style for the prompt. Follow MAP_STYLE.md and DETAILS_BOOK section 5.
Studio checks (owner): two accounts, stand on pad 1 and pad 2, trade an item, a part, a paint and a vehicle, watch for the yellow
flash and the 3 second countdown, cancel by walking 60 studs away, and try to offer a coins field from the command bar.
