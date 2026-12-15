# Social hooks audit (C87, claude, 2026-12-15)
Code reading only; nothing tried live.

| Hook | State | Gap |
|---|---|---|
| Friends sales bonus (+5% per friend, max +15%) | ON (`friendsBonus`) | none known; a HUD line showing the bonus is worth checking in Studio |
| Convoy team bonus (+5% per contributor, max +15%) | built, `convoyV2` OFF; `ConvoyUi.client` exists | flag is off, so nobody sees it. Turn on only after a two-account Studio test |
| Weekly rescue and haul boards | numbers built (`WeeklyRescueTop`, `WeeklyHaulTop` attributes), flags OFF | no board screen reads them yet: CivicBoards owner (Codex or Gemini) must add a read-only list. Logged in AI_LANES |
| Seeing a friend's garage | `GarageInspect.luau` exists on the client | not verified that it works on another player or that it is limited to showing, never changing, anything |
| Trading, auction | OFF, `tradingKill` is the master switch | stays off until the two-account test passes |

## Suggested order
1. Two-account Studio test of `convoyV2` and the friends bonus HUD line.
2. Board screens for the two weekly boards, then switch the flags on.
3. Garage inspect check on a second player.
4. Trading last.
