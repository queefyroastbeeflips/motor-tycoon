# Test place (owner decision 2026-12-15)

The owner allows Studio QA to publish new builds to the TEST place only, to test saving, rejoining and multiplayer on real Roblox servers.

TEST_PLACE_ID: (owner to fill in; until this line has a number, nobody publishes anywhere)
TEST_UNIVERSE_ID: (owner to fill in)

Rules
- Publish only when the open Studio place ID equals TEST_PLACE_ID. Check it first, every time. If it does not match, or the ID above is empty: do not publish.
- Never publish to the live game (the main Motor Tycoon: Salvage and Haul place). Releasing is the owner's job only.
- The repo (main branch) is the source of truth. All development lives in the repo and syncs through Rojo, so there is nothing to port by hand: when a build is good, the owner publishes the same repo build to the main place.
- The TEST place should mirror the live game: the owner copies the original Salvage and Haul place into the TEST place once, then QA keeps it in sync with Rojo and publishes to it.
- Keep test saves separate: use throwaway test accounts and record what was tested in docs/tickets/studio/LATEST.md.
