# Phase 4.4 — Job-change help output correction

Based on the user’s Phase 4.3 in-game tests: main-job changes generated repeated legacy command lists (twice on WAR and four times on BLM); subjob changes did not.

## Changes
- Disabled the obsolete `PrintHudCommands()` output in the archived combat engine, without removing its job/packet/draw event handlers.
- Master `/hud help` remains the only user-facing help response.
- Updated master addon version to `0.4.4-dev`.
- No changes to spell ordering, sticky logic, or pet/combat display engines.

## In-game verification required
1. Initial addon load prints one master startup announcement.
2. Change main job to WAR and BLM; no help lists should appear.
3. Change subjob; no help lists should appear.
4. `/hud help` prints exactly one master command list.
5. Combat, Pet and Spell HUDs update normally after main/subjob changes.
6. Spell order, sticky preferences, recasts and config persistence remain functional.

This ZIP has been structurally checked but has not been run inside HorizonXI.
