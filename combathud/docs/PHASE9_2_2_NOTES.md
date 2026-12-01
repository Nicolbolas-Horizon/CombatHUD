# Phase 9.2.2 — Experimental Scaling and Palette (0.9.2.2-dev)
Based on validated Phase 9.2.1. Phase 9.1 remains the authoritative moderator submission; this build is experimental, not approved.

- Appearance tab in /hud: independent 50–200% scale in 10% steps for abilities, spells, debuffs, pet and COR roll windows. Font height, line spacing, width, padding and hitboxes follow scale; positions remain in screen pixels. Borders remain one pixel. Existing schema 3 preferences retained; new appearance preferences are per character.
- Shared editable semantic RGB palette, including external status rows. READY uses the same palette entry across ability, spell and pet timers. Pet recast text has a separate preallocated font pool; existing PUP maneuver rows remain intact.
- Startup module timings printed using os.clock (runtime-dependent CPU/elapsed timing, not a guaranteed wall-clock measurement). No deferred loading or maintenance scheduler introduced. Gameplay responsiveness takes precedence over startup speed; resource optimization is deferred to 9.2.3.
- No changes intended to packet parsing, cooldown calculations or tracking policies.

## Validation required in Ashita
1. Confirm version on load and /hud status; record module startup timings on both computers.
2. Open Appearance; test all five scales at 50%, 100%, 200% and intermediate steps. Check text, borders, hitboxes, dragging, hidden windows and position persistence. Large windows may extend beyond screen; automatic screen clamping is not implemented.
3. Change READY, active, cooldown, warning, blocked, heading and target colours; verify corresponding windows and external status rows. Reset defaults; reload and switch characters to verify persistence/isolation.
4. Verify pet timer alignment, PUP maneuver/overload rows, BST charges, SMN, COR, WAR/BLM external rows and spell/debuff behaviour. Check unload/reload for orphaned timer fonts.
5. Check normal/combat performance, job/zone changes and extended same-zone play. No live Ashita validation performed in development environment. Lua 5.4 syntax checks and standalone appearance tests are not a substitute for LuaJIT/Ashita testing. ImGui slider and colour picker bindings require live confirmation.
