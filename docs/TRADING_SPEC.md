# TRADING SPEC (player to player)

Status: SPEC ONLY. Not built. Flag `trading` will ship OFF. Decided by Parker: NO COINS IN TRADES (items and parts only).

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
