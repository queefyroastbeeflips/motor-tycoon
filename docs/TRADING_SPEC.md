# TRADING SPEC (player to player)

Status: SPEC ONLY. Not built. Flag `trading` will ship OFF. Needs Parker's choices below before code.

## Goal
Two players in the same server swap items and parts directly, with coins optional. It must be impossible to dupe, scam by timing, or mint money.

## Reuse, do not duplicate
- Items.add / data.items (cap 200) and PartEntry ids (own `h` sale history, v13) are the things traded.
- Auction escrow pattern: items leave the owner's inventory into escrow, never copied.
- Money only through Ledger. New kind: `trade` (coins move player to player: one sink, one source, fee burned like `auction`).
- Remotes.NAMES, RateLimit.LIMITS and a docs/REMOTES.md row for every remote. Flag in Flags.luau.

## Flow
1. A sends TradeRequest(targetUserId). Server checks: both in server, within 40 studs, neither in a trade, neither on cooldown, both past tutorial, flag on. B gets a toast with Accept/Decline (30 s expiry).
2. On accept the server opens a Session {a, b, offerA, offerB, lockedA, lockedB, confirmA, confirmB, version}.
3. TradeOffer(sessionId, items[], coins): server validates ownership of every id, no duplicates, max 8 items per side, coins <= wallet. Any change to an offer resets both locks and confirms and bumps `version`.
4. TradeLock then TradeConfirm: each side must confirm the same `version`. Minimum 3 s between a change and confirm being allowed (stops last-second swaps).
5. Commit, one synchronous server step with no yields: re-validate everything, check both inventories have space, move items, Ledger the coins, save both players. If anything fails, nothing moves and both get a toast.
6. Cancel on: either leaves, distance > 60, death or vehicle teleport, server shutdown, 120 s idle. Nothing is ever held outside the session, so a crash loses nothing (items stay in the owner's data until commit).

## Anti-exploit rules
- Server owns the session; the client sends ids only, never values or names.
- Offered items are flagged `locked` while offered: cannot be sold, auctioned, installed or salvaged. Cleared on cancel or commit.
- Per-trade and per-day coin cap (proposed: 100,000 per trade, 500,000 per day per player) to blunt RMT and alt-feeding.
- Account age and playtime gate (proposed: 1 hour played) so fresh alts cannot receive.
- Starter and quest-bound items (`bound = true`) cannot be traded.
- Rare wreck and event items tradeable, but each trade is logged (both ids, items, coins, time) for moderation.
- Rate limits: TradeRequest 0.5/s burst 2; TradeOffer 4/s burst 8; Lock/Confirm/Cancel 2/s burst 4.
- Block list: a player can set `allowTrades` in Settings (off = invisible to requests).

## UI
Window with two panels (yours, theirs), item grid, coin box, Lock and Confirm buttons, a clear yellow "they changed the offer" flash, and a 3 s countdown on Confirm. Gamepad and phone friendly. Prompt on a nearby player: "Trade".

## Tests (harness, no geometry)
Pure module Config/Trade.luau: validateOffer, canCommit, nextState, daily caps. Tests: dupe attempt, offer change resets confirms, wallet shortfall, full inventory, bound item, over-cap, version mismatch, cancel returns nothing lost, double commit idempotent.

## Decisions for Parker (defaults in bold)
1. Allow coins in trades? **Yes, capped** / items only.
2. Coin caps: **100k per trade, 500k per day** / other.
3. Playtime gate: **1 hour** / none.
4. Trade fee: **none on items, 2% burned on coins** / none.
5. Vehicles tradeable? **No for v1** (only parts, items, paint) / yes later.
6. Ship in Update 1 behind flag `trading` OFF until the two-account test passes.

## Build order
Trade.luau + tests, then TradeService, remotes and rate limits, REMOTES.md, then the UI, then the two-account Studio test.
