# Gold Bolts, rolls, auction house and light pay-to-win

Owner decision, 2026-12-04. This replaces the older "cosmetic only, no random paid items, no trading" rules wherever
they disagree (MAP_BALANCE_AND_ROBUX 6, PLANNER trading and monetization notes, PASS_AND_DAILIES rule 1 and 4).
All numbers are TEST VALUES. Nothing is sold until the owner creates the products and approves the prices.

## 1. What money can buy (light, not in your face)
Owner's words: light time savings, a rare currency that can also be paid for, a season pass, rolls, nothing blatant.
- Game pass "Foreman": machines and restoring 25% faster, truck bed 25% bigger, one extra machine job.
- Developer products: Gold Bolt packs.
- Season pass: as in PASS_AND_DAILIES, plus some Gold Bolts on both tracks.
- Never: paid-only zones, paid-only story, 2x coins, or a paid vehicle that out-earns the best free one.
- No pop-ups pushing a sale. The shop is a button the player opens.

## 2. Gold Bolts
- The rare currency. Earned slowly (day 7 of the daily streak: 10; later the pass and rare finds) or bought.
- Never traded, never turned straight into coins. Coins are never sold for Robux.
- Saved as data.bolts. Only server/Services/Bolts changes it.

## 3. Rolls
Because Bolts can be bought with Robux, every roll is a Roblox "paid random item", even with earned Bolts.
Rules we follow (check the Creator Hub page again before release:
https://create.roblox.com/docs/production/monetization/paid-random-items):
- Every outcome and its percentage is shown before rolling, adding up to 100.
- Pity changes the odds, so the odds shown change with it and the rule is written next to them.
- PolicyService ArePaidRandomItemsRestricted players cannot roll. If the check fails, treat as restricted.
- Every roll gives something.

| Crate | Gives | Needs first | State |
|---|---|---|---|
| Parts | one car part, rarity and condition | nothing new | server and screen built |
| Paint | roll-only paints (wraps later) | nothing new | built |
| Vehicle | looks variants and sidegrade vehicles | vehicle models | to design |
| Boost | timed time-saving boosts | boost timers | to design |

Parts crate: 5 Bolts. Crusher cubes are not in it. Rare, Epic or Legendary guaranteed: the 20th roll without an Epic or better gives Epic or
Legendary. Odds are in Config/Rolls.

Paint crate: 3 Bolts. Sandstorm 37.5%, Matte Olive 37.5%, Candy Apple 20%, Chrome 5%; Chrome certain by the 30th
roll. Duplicates are possible and are only worth something once they can be traded, so do not switch the Paint crate
on before the auction house. When an item can be sold, repaint trucks whose last copy leaves.

## 4. Auction house (build after rolls)
- Tradeable: car parts, restored cars, roll items and cosmetics. Locked: game passes, Bolts, pass and story rewards.
- Coins only. 10% fee, burned. Price floor and ceiling per item, a limit on listings per player.
- Every item has a server-made id and keeps a history (made by, when, each sale).
- IsPaidItemTradingAllowed is checked for roll items. Players it forbids cannot list or buy them.
- Dupe safety, in this order: take the item from the seller and save; then create the listing; a sale is one
  UpdateAsync that only one buyer can win; take the buyer's coins and save before giving the item; the seller
  collects payment later. A crash may delay an item but never makes two.
- Needs a published test place with two accounts before it is switched on. Studio alone cannot prove it.

## 5. Build order
1. Bolts and the Parts crate on the server (done, flag rolls, off).
2. Roll screen with the odds, then the Studio check (done).
3. Item inventory with ids, then the Paint crate (done).
4. Auction house on one server, then across servers.
5. ProcessReceipt for Bolt packs and the Foreman pass (needs product ids from the owner).
6. Vehicle and Boost crates, season pass.

## 6. Owner steps
Create the game pass and developer products in Creator Hub, pick prices, send the ids. Answer the maturity and
compliance questionnaire saying the game has paid random items and trading.
