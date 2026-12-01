# CombatHUD Phase 3 — Experimental combat engine bridge

This is an installable *compatibility integration*, not a completed native module migration.

- Keeps the user-supplied Experimental 4 combat source **unchanged** under `legacy/combat_engine.lua`.
- Wraps legacy `ashita.events.register` and `unregister` in an isolated event registry and forwards command, draw, mouse, key and packet callbacks from the single master addon.
- Calls legacy load/unload handlers when the Combat module is enabled/disabled.
- Retains Phase 2 settings, UI, and the disabled Spell/Debuff placeholders.
- The legacy combat engine still has its own config UI and personal gear-state commands.
- The master global hide flag is saved but NOT wired into legacy rendering; legacy `/hud autohide` remains available.
- The new Always/Main Only/Sub Only/Never tracking rules, job ordering merge, unified auto-hide, gear-state extraction and shared config migration are **not implemented yet**.

## Installation and testing

Back up the Phase 2 build and standalone gameplay addons first. Unload standalone CombatHUD. Replace the experimental `addons/combathud/` folder with the folder in this ZIP. Load `/addon load combathud`.

1. `/hud config` opens master configuration; toggle Combat off/on and verify HUD fonts and backgrounds disappear/reappear.
2. Verify ability recasts, SP abilities, pet and COR roll panels for relevant jobs.
3. Verify Shift-drag, job changes, zone transitions and legacy config behavior.
4. Verify `/hud status`, settings save/reload, and that `/hud hide` is NOT yet expected to hide legacy combat.
5. Verify standalone SpellHUD and DebuffHUD can still run alongside this experimental build.

**Risk:** Legacy code contains multiple independent event handlers and direct Ashita resource management. Bridging them is deliberately conservative, but requires in-game testing. Do not replace the standalone play backup yet.
