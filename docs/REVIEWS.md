# Reviews

## C6 Exploit review: money and item creation (claude, 2026-12-15)
Method: read `Ledger.luau` and every `Ledger.source/sink` call site in `src/server` (32 sites, 18 kinds), plus direct `data.money` writes. Offline reading only; nothing was run in Studio or against live data. Test: `tests/test_ledger.luau`.

### Door check
- `data.money` is changed only in `Ledger.source/sink`. Other writes are in `DataService` self-test code (`DevData` actions, Studio only) and `WorldService` `DevVehicles` "money" (a BindableEvent in `ServerStorage`, created only under `RunService:IsStudio()`, so unreachable by clients).
- `Ledger.source` refuses NaN, infinity, zero, negative and no-profile. `Ledger.sink` refuses NaN, infinity, negative, no-profile and overdraw. Pinned in the test.

### Paths reviewed
| Path | Result |
|---|---|
| Sell (`EconomyService.sellAll`) | Takes stock first (`TruckStock.take`), pays after; amount is server computed. OK |
| Contract (`ContractService.deliver`) | Index validated, expiry checked, materials taken before pay, reward from the server list. OK |
| Restore sale | `data.restore = nil` before `Ledger.source`, no yield between: cannot be sold twice. OK |
| Auction buy/collect | Seller listing removed and saved before the buyer sink; `busy` lock per player; own listing refused; `auctionDue` zeroed before pay and restored on failure. OK |
| Codes | `discoveries[key]` set before the reward. Redeem is rate limited to 0.5/s (test_remote_validation). OK |
| Shop, plot, decor, parts, recipe | Price computed on the server, funds checked, no yield before the sink. OK |
| Daily, jobs, codex, objective, rumor, barn, event | Server-side amounts, once-per-key flags. Not re-audited line by line; no client amount seen. |

### Findings (none exploitable from a client as far as read; for the owning lanes)
1. **Unchecked sink results** in `PlotService` (yard expansion) and `RecipeService` (build coins): they check `data.money < price` first and nothing yields, so the sink cannot fail today, but the code would grant the item for free if a yield is ever added between check and sink. Fix: `if not Ledger.sink(...) then return false end`. (Plot/Recipe owner: Codex lane.) `ShopService.purchase` has the same shape.
2. **Unchecked source results**: many callers add `stats.totalEarned` even if `Ledger.source` returned false (no profile / bad amount). Harmless now because amounts are positive constants, but a zero price (for example `Restore.price` of an empty job) would still count tier progress without money.
3. **Unknown kind is allowed** (warn only). A typo does not create money, but it hides income from the analytics economy log. The test lists every current kind; add new kinds to both.
4. **Flags do not block**: the outlier and cash-per-hour checks only flag. With limits 10x median and 3x the tier ceiling this is acceptable for release; revisit if the flag log shows real hits.
5. **Shadow check** only flags unexplained changes every `SHADOW_CHECK_SECONDS` and then resyncs, so it is detection only.

### Not covered
Trade (player to player items), Winch recovery pay, PartWorld sale pay and Convoy split pay were not read line by line (C7 covers convoy payouts). Item duplication through save/rejoin is covered by C3 tests in `tests/test_game_data.luau`.

## C15 DataStore failure modes (claude, 2026-12-15)
Offline, fake store, `tests/test_datastore_failures.luau`. Verified: retries stop after BACKOFF+1 = 5 tries with waits 1,2,4,8; an exhausted load returns nil and writes nothing; an exhausted autosave leaves the profile dirty and intact and the next one lands it; a failed release keeps the lock; a record with empty data gets defaults; a record with no data, string data or a non-table plot fails closed and is left untouched; a v1 record upgrades with its money.
Gaps found:
1. A record from a NEWER schema version (rollback build) loads but `migrate()` relabels it to the current version. No data is lost today, but a later migration step could misread it. Fix idea: refuse to load, or keep the higher number. Pinned in the test as "GAP pinned".
2. A corrupt record makes a player's load fail every time (fail closed, correct) but the player just gets the retry/kick path; there is no operator-visible flag. Fix idea: log the key once.
3. Not covered offline: real DataStore budget numbers and throttling queues (Studio / live only).

### Ledger kinds (C13, checked by tests/test_ledger_kinds.py)
Every literal kind at a `Ledger.source/sink` call site, with the files that use it. A new kind fails the Python test until it is in `Ledger.KINDS`, in `tests/test_ledger.luau` and listed here.

| Kind | Call-site files |
|---|---|
| `auction` | AuctionService |
| `barn` | BarnService |
| `code` | CodeService |
| `codex` | CodexService |
| `contract` | ContractService, ConvoyService |
| `daily` | DailyService, JobService |
| `decor` | DecorService |
| `event` | EventService |
| `objective` | ObjectiveService |
| `parts` | PartsService, RecipeService |
| `partsale` | PartWorldService |
| `plot` | PlotService |
| `recovery` | WinchService |
| `restore` | RestoreService |
| `rumor` | BulletinService |
| `sell` | EconomyService |
| `shop` | ShopService |
| `sinister` | SalvageService |

## C22 Performance budget (claude, 2026-12-15)
`python tools/perf_budget.py` (tested by `tests/test_perf_budget.py`) computes remote traffic from `RateLimit.LIMITS`. Today: 28 limited remotes; busiest are RequestYard, RequestCodex and SetPaint at 600 requests/min/player each; realistic worst case per player (top 3 at full rate, rest at 10%) is 2,209/min, and 30 players is 66,258/min (about 1,100/s), inside the 100k budget. Budgets are assumptions, not Studio measurements. Road Part count stays in `tests/test_map_budget.luau` (415 of 1500). Not covered offline: server tick time per service and live instance counts (Studio profiler needed). Finding: RequestYard, RequestCodex and SetPaint allow 10 requests/s, higher than any gameplay needs; lowering them to about 2/s would cut worst-case traffic by roughly a third (owner/Gemini client check needed first).

## C24 Test quality pass (claude, 2026-12-15)
`python tools/coverage_list.py` lists services no test mentions: 72 services, 44 mentioned, 28 not (ArrivalService, BarnService, BulletinService, BuriedCadillacService, CelebrateService, CheckpointService, ConditionalWreckService, DecorService, EventParticipation, EventService, FirstTipService, GhostCarService, GuideService, HornService, LightingService, LightsService, MudService, NightWreckService, PartsService, RadioWreckService, RegionSpawnService, SalvageService, ScrapRushService, ShowroomService, TitleService, TruckHelpService, WinchService, WorldService). No test is without a check or only constant-true. Added `tests/test_title_service.luau` (was untested: select validation, single choice, stale fallback, handler rate limit and junk). Next by risk: SalvageService (529 lines, pays out), DecorService, PartsService, EventService. "Mentioned" is a name match, not line coverage.
