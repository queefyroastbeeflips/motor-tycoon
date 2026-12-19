# Unfinished release drafts

These sources were preserved from main during release recovery. They are outside
the Rojo source tree because they call missing APIs or duplicate working systems.

- ChainHintsUi references a nonexistent remote and server data from the client.
  PlotService already renders adjacency link arrows.
- Customizations references server-only services from a client script and creates
  an unregistered remote. GarageInspect and SetPaint provide the working paint path.
- GarageCustomizationService had incomplete save/paint APIs, overwrote selections
  on join and attempted a nonexistent data deletion on leave. The active module
  retains only its contract reward hook, gated off pending QA.
- TrophyCosmeticService duplicated WeeklyBoardService, overwrote its display every
  second and called a nonexistent money API. WeeklyBoardService remains active.
  Cosmetic trophy awards remain unfinished.
- RestorationService and RivalsService reference missing services and event APIs.
  Their startup calls are parked. Existing RestoreService remains active.

These features require implementation tickets and focused checks before returning
to src. Moving these drafts does not complete their feature tickets. This directory
is excluded from the game build. Source content is retained for review.
