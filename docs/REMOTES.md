# Remotes and prompts: limits and validation (planner E2)

Source of truth for the numbers: `src/server/Util/RateLimit.luau` (`RateLimit.LIMITS`). Keep this file in step.
Limiter: token bucket per player per key. `rate` = tokens added per second, `burst` = bucket size.
Over the limit the request is dropped and counted. A flood is a second with at least one drop; 3 flood seconds
inside 60 s set the player attribute `FloodFlag`, write a warn line, and add an entry to `RateLimit.flags`
(ring buffer of 200). Studio hook: `DevRemotes(player)` prints the drop count and the flag.

## Client to server remotes

| Remote | Limit (rate/s, burst) | Validation before the service sees it | Handler |
|---|---|---|---|
| Purchase | 2, 4 | shopId and itemId must be strings up to 64 chars; player within 30 studs of that shop stand (Util/Range); ShopService checks shop, stock, money | init.server.luau |
| PlaceMachine | 5, 10 | machineId a key of Config/Machines; cx, cz integers 0-64; rot integer 0-3; PlotService checks bounds, overlap, ownership | PlotService |
| RequestYard | 2, 4 | no arguments | PlotService |
| RequestCodex | 2, 4 | no arguments | CodexService |
| SetPaint | 2, 4 (plus the older 0.5 s gap) | index checked in VehicleService.setPaint (integer, existing colour, unlock rules) | VehicleService |
| BuildAction | 5, 10 | flag building on; "place" or "remove"; piece id, cell, level and turn checked against Config/Build; own yard only, owner within 24 studs of it; cap, overlap, machines, materials checked | BuildService |
| PlotAccess | 4, 6 | "set" or "clear"; user id and role types checked; only players here or already listed; own lists only | PermissionService |
| Sprint | 5, 10 (releasing is never limited) | only `true` counts as held; stamina and speed are server side | SprintService |
| Horn | 1.6, 1 | no payload; ignored unless Audio.IDS.horn is set; the player must sit in the driver's seat of their own spawned truck | HornService |
| RedeemCode | 0.5, 3 | a string; Config/Codes.check tidies it (letters and digits, upper case), refuses unknown, used and expired codes | CodeService |
| Lights | 2, 4 | only a boolean; the player's own spawned vehicle (VehicleService.get); sets its Lights attribute and manual mode | LightsService |
| Settings | 2, 10 | key a Config/Settings key (or "reset"); value the right type, numbers finite, clamped and snapped (Settings.clean) | SettingsService |
| PinGoal | 2, 5 | itemId a string up to 64 chars ("" clears); Config/Pin checks a shop sells it and the player does not own a one-off | ObjectiveService |
| TruckHelp | 1, 2 | only "flip" or "recall"; own truck, distance, tilt, speed and cooldowns (10 s / 45 s) are server side | TruckHelpService |
| RollAction | 2, 4 | flag rolls on; "open" or "roll"; crate id a key of Config/Rolls; server checks PolicyService, Bolts and Stash room | RollService |
| DeliverContract | 0.5, 1 | index integer 1-3; player within 30 studs of the Contract Board (Util/Range) | ContractService |
| TradeRequest | 0.5, 2 | flag trading; user id a whole number; target in this server, not the asker; both loaded, past the tutorial and the 1 hour play gate, under 20 trades today, not in a trade, not on cooldown, `allowTrades` on; both alive and within 40 studs | TradeService |
| TradeReply | 2, 4 | flag trading; request id a string matching the open invite for this player; accept only counts as `true`; both still within 40 studs | TradeService |
| TradeOffer | 4, 8 | session id a string (up to 64) of a session this player is in; list of `{ kind, id }` (kind item, part, skin or vehicle; id a string up to 64), at most 8, no repeats; any coins, money, cash, price, robux, bolts or gold field anywhere refuses the whole offer, other unknown fields are ignored; every id must be owned and tradeable (Config/Trade.validateOffer) | TradeService |
| TradeLock | 2, 4 | session id as above; boolean only (true locks, false takes the lock back and counts as a change) | TradeService |
| TradeConfirm | 2, 4 | session id as above; version a number that must equal the session version; both locked; at least 3 s since the last change | TradeService |
| TradeCancel | 2, 4 | session id as above | TradeService |
| JobAction | 2, 4 | flag dailyJobs; action is exactly "claim", "reroll" or "open"; index a whole number naming one of the player's own three jobs; claim only pays a finished, unclaimed job (marked claimed before the pay), reroll only an untouched job and once a day | JobService |
| CrewAction | 1, 2 | flag yardCrew; action is exactly "hire"; everything else ignored; YardCrewService.hire checks tier, free slot and money and pays through Ledger kind crew_hire |
| PassAction | 3, 6 | flag seasonPass (the server publishes nothing and pays nothing while off); action exactly "claim", level a number and track a string, else only a refresh is sent; SeasonPassService.claim checks the level is reached, the track owned and the reward unclaimed, marks it claimed before paying through Ledger | SeasonPassService |
| AuctionAction | 3, 6 | flag auction; action exactly "open", "list", "cancel", "buy" or "collect", anything else dropped; ids, price and quantity checked in AuctionService (own listing, stock, cash); the player is held while a sale settles so a leave cannot half-save it | AuctionService |
| TrialAction | 2, 4 | flag timeTrials; action exactly "start" (id must be a known trial string, player within 60 studs of its start) or "finish"; the server owns the clock, checks distance, speed cap and cooldown; reward and best time are server-side; the result goes back as the TrialLast display attribute | TimeTrialService |
| WinchAction | 6, 10 | flag winch; action exactly "hook", "reel" or "release"; reel counts only a literal true; release and stopping the reel are never limited, so a cable cannot be left taut; the pull itself is server physics | WinchService |

Server to client only (no handler): JobState, TradeInvite, TradeState, Notify, OpenShop, YardState, Objective, ContractState, CodexState, DismantleStep, DecorState, Celebrate, TitleState, PlotAccessState, PartsState, RollState, PartRoutes, ConvoyState, WinchState, AuctionState (the server sends these; a client firing one reaches no handler).

## ProximityPrompts

Every state-changing prompt is connected with `RateLimit.connectPrompt(prompt, key, handler)`:
- range check: the player's root must be within the prompt's MaxActivationDistance + 6 studs of the prompt's part;
- rate: one trigger per (HoldDuration x 0.8) seconds, at least 0.25 s, with a separate bucket per prompt.

Prompts covered: salvage dismantle, dealer, shops, garage, yard office (travel and expand), contract board,
stations (WorldService); machine use and pickup (PlotService); bundle carry and load (BundleService);
vehicle load (VehicleService); cargo unload (CargoService); barn find, restore, sell, display (BarnService);
Buried Cadillac dig; radio tune; showroom shelves. Services keep their own owner and range checks as well.

## Verified (Studio, 2026-12-01; limits for RequestYard, RequestCodex, SetPaint were 10/10 then, now 2/4 offline-tested only)
- 200 RequestCodex in one burst: 10 accepted, 190 dropped. 50 SetPaint and 50 RequestYard in later seconds:
  10 each accepted. Total dropped 270, FloodFlag set on the third flood second.
- SellAll(NaN), SellAll({}), SellAll(100k string), StartJob(NaN, inf), PlaceMachine(inf, -inf, table),
  DeliverContract(NaN), Purchase(table, 5k string), Dismantle(ReplicatedStorage) were all dropped with no error.
- The real hold-E dismantle prompt still works by hand through connectPrompt (two holds, "Stripped!" toast).

Removed 2026-12-03 (planner Q20): the Dismantle, SellAll and StartJob remotes. No client used them and they let an exploiter sell,
process or strip from anywhere. Selling, processing and dismantling go through ProximityPrompts only. Older test notes above that
mention them are history.

V2-12 (2026-12-05): WinchAction (client to server, 6/s burst 10): "hook", "reel" true/false, "release". Resting and releasing are never limited. WinchState is server to client only.

Auction house (2026-12-05): AuctionAction (client to server, 3/s burst 6): "open", "list", "cancel", "buy", "collect".
All prices and ownership are checked on the server. AuctionState is server to client only.

Trading (flag trading, ships OFF, docs/TRADING_SPEC.md): six client to server remotes above, TradeInvite and TradeState server to client. The server owns the session; the client sends ids only and the server reads names, values and ownership from the player's own save. No remote can carry coins and no Ledger kind exists for trades. TradeService connects nothing while the flag is off. The commit re-checks everything and moves both sides in one step with no yields (Config/Trade.commit), then saves both players. Offered things are locked in server memory only (TradeLocks), so a crash or a leave loses nothing.

## Requested Remotes (Gemini G12 -> Claude)
- **Request: `RenameVehicle` (client -> server, 2/s burst 4)** — Validate ownership, filter/length-cap (`<= 20` chars) via Roblox TextService/profanity filter, persist `customName` per `vehicleId` in `PlayerData`, and replicate as a `Nickname` attribute on the spawned truck model so `GarageInspect` persists across rejoins.
- **Request (optional if vehicle wear is added): `RepairVehicle` (client -> server, 1/s burst 2) + `ConditionPct` attribute** — `GarageInspect` already reads `truck:GetAttribute("ConditionPct")` when present and defaults to `100%` cleanly while no wear system exists.

## Requested Remotes (Gemini G19 -> Claude)
- **Request: `PassAction` (client -> server, 2/s burst 4)** — `"open" | "claim"` with `(level: number, track: "free" | "premium")`. Validates `Flags.Pass`, `level <= state.level`, `track == "premium"` checks `MarketplaceService:UserOwnsGamePassAsync` idempotently before granting reward in Ledger/PlayerData, enforcing weekly XP caps server-side.
- **Request: `PassState` (server -> client) + `PassActive` attribute on `ReplicatedStorage`** — Payload `{ xp: number, level: number, weeklyXp: number, weeklyCap: number, hasPremium: boolean, claimedFree: { [number]: boolean }, claimedPremium: { [number]: boolean }, open?: boolean }` matching `Config/Pass.PassState` so `PassUi.client.luau` replaces its `Config/Pass.mockState()` preview automatically.

## C5 audit (claude, 2026-12-15)
Every one of the 28 client to server remotes in `Remotes.NAMES` has a `RateLimit.LIMITS` entry and calls
`RateLimit.allow` in its handler (TradeService through its `limitKey`, Purchase in `init.server`). Pinned by
`tests/test_remote_validation.luau`. Rows missing from the table above:

| Remote | Limit (rate/s, burst) | Validation before the service sees it | Handler |
|---|---|---|---|
| PartsAction | 4, 6 | `kind` exactly "buy", "fit", "build" or "open", anything else is ignored; part or recipe id checked in PartsService / RecipeService (ownership, cost, Stash) | PartsService |
| DecorAction | 4, 6 | `kind` exactly "buy" or "place", anything else ignored; item id and slot 1..8 checked in DecorService (owned, own yard) | DecorService |
| ModerationAction | 2, 4 | `kind` exactly "report", "block" or "unblock"; flag moderation; report id and reason checked by Config/Moderation.canReport (cooldown 30 s, 5/h, once per target per day, fixed reasons); block list max 50 | ModerationService |
| TitleAction | 4, 6 | `kind` "select" or "open"; title id must be an earned title (TitleService.select) | TitleService |

**Gaps found (nothing changed in runtime files; for the owning lane):**
1. `RateLimit.allow` with a key that has no `LIMITS` entry warns and returns true (fail-open). A new remote with a typo in
   its key is unlimited. The new test lists all client remotes so a missing entry fails offline; a stricter option is
   to return false for unknown keys (Codex/server lane decision).
2. Handlers take `unknown` payloads and validate by type in the services; the checks are spread over 20 files, with no
   shared "payload shape" helper. Good for now, but an audit per handler is by reading, not by test. A table-driven test
   per service with a fake remote would be the next step (needs a harness that exposes OnServerEvent).
3. Flood flag timing (3 flood seconds in 60 s) is only Studio-verified (2026-12-01); the harness cannot fake `os.clock`
   (`os` is read-only), so it is not covered offline.
4. Requested remotes (RenameVehicle, RepairVehicle, PassAction, PassState below) are not built; they need a limit entry
   and a row here when they are.

### C16 update (claude, 2026-12-15)
Gap 1 is closed: `RateLimit.allow` now refuses (returns false, warns) a key with no `LIMITS` entry instead of allowing it. Every shipped key, including the six Trade keys, has an entry and is pinned in `tests/test_remote_validation.luau`. Prompts pass an explicit limit, so they are unaffected. Not verified in Studio.

## C77 audit (claude, 2026-12-15)
- All 50 names in `Remotes.NAMES` are listed in this file. `python tools/check_all.py` now fails if a new remote is missing here or has a debug-like name (debug, dev, admin, cheat, give).
- No debug or Studio-only remote exists in `Remotes.NAMES`. The Studio hooks are server-side BindableEvents under `ServerStorage` created only when `RunService:IsStudio()` is true (for example `DevRemotes`). ServerStorage is never replicated to clients, so an exploiter cannot fire them, and live servers never create them.
- Studio-only client code (`UiAudit`, the `ForceCompact` branch of `MenuToggle`) returns when `RunService:IsStudio()` is false.
- Gaps: none new. Flood-flag timing is still only Studio-verified.
