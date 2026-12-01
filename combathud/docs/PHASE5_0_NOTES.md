# CombatHUD v0.5.0-dev — Phase 5.0 initial DebuffHUD integration

This is a compatibility migration of the exact uploaded standalone debuffhud.lua into a legacy module.

Changes:
- Unified master dispatches d3d_present, packet_in, key, mouse, and other existing event kinds to DebuffHUD.
- DebuffHUD load/unload lifecycle is controlled by the master module toggle.
- Original standalone startup help/version announcement suppressed.
- /hud debuffs clear replaces the old /dhud clear.
- The Debuffs section of the unified config explains the current controls.

Not yet migrated: fine-grained debuff selection/configuration, unified display styling, and master show/hide behaviour. The legacy debuff position file remains in use.

TEST: load with standalone debuffhud unloaded; verify multiple enemies, short monster IDs, wear-off alerts, death removal, shift-drag, zoning, disable/re-enable, and reload persistence. Do not run standalone DebuffHUD concurrently.

Source and archive checks are not equivalent to in-game testing.
