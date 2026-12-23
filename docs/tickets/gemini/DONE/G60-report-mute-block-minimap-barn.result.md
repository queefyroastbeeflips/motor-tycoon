# G60 & C67 Result — Report / Mute / Block UI Polish & Minimap HiddenBarn Ping

- **Status:** DONE
- **Changed files:**
  - `src/client/ModerationUiHelper.luau` (new): pure helper for `BlockedIds` parsing, local chat mute state + `TextChatService` (`TextSource.CanSend` & `OnIncomingMessage`) integration wrapped safely in `pcall`, 2-step confirmation state machine for both `Report` and `Block`/`Unblock`, inline status feedback messages (`Strings.fmt`), and viewport-aware `rowLayout` / `openerLayout` (`>=44 px` touch buttons, phone-safe opener).
  - `src/client/ReportMenu.client.luau`: wired `ModerationUiHelper`, per-player `Mute`/`Unmute` toggle, 2-step `Block`/`Unblock` confirm, animated `StatusBanner` (`Motion.tween`), phone-safe `ReportOpen` placement, `UiKit.fit(card, 460, 400)`, `UiKit.enforce`, `UiKit.focusOnOpen`, `UiKit.closeOnB`.
  - `src/client/Minimap.client.luau`: added `"Barn"` (`"B"`, amber/gold) marker + `"BarnScale"` `UIScale`, extended `positionOf` to resolve `Folder` instances, and wired `BarnReady` + `Workspace.HiddenBarn` (`LockedGarage` / `ClassicChassis` / folder center) pulsing marker respecting `isReducedMotion()`.
  - `tests/test_moderation_ui.luau` (new): offline unit tests for mute state, `TextChatService` filtering, 2-step report/block confirm, `rowLayout` >= 44 px geometry, `openerLayout` phone non-overlap, and `ReportMenu` source contracts.
  - `tests/test_minimap.luau`: added C67 `BarnReady` ping & reduced-motion pulse checks.
- **Verification:**
  - `stylua --check src/client/ModerationUiHelper.luau src/client/ReportMenu.client.luau src/client/Minimap.client.luau` -> exit `0`
  - `selene src/client/ModerationUiHelper.luau src/client/ReportMenu.client.luau src/client/Minimap.client.luau` -> `0 errors, 0 warnings, 0 parse errors`
  - `python tools/run_tests.py --require-types` -> `PASS test_moderation_ui.luau`, `PASS test_moderation.luau`, `PASS test_minimap.luau`, `PASS test_ui_contracts.luau`, `PASS test_string_keys.luau`, `PASS test_strings.luau`, `PASS test_motion.luau`, `types: 0 new`.
- **Studio Check Needed:**
  - With `ModerationOn = true` (pc & mobile emulator): verify `ReportOpen` clears bottom-right HUD/drive buttons, open `ReportMenu`, test `Mute`/`Unmute` (blocks TextChatService messages locally), test 2-step `Block`/`Unblock` confirm and `StatusBanner` feedback; with `BarnReady = true`, verify the `"B"` HiddenBarn marker appears and pulses (or holds steady under Reduced Motion) on `Minimap`.
