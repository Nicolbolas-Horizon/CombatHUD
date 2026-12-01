# CombatHUD Phase 7.1 — conservative configuration consolidation

- Schema 2 saves only `visibility` for the four components. The redundant schema 1 `modules.enabled`, `modules.menuHide`, and `modules.hideEmpty` fields are no longer written to the unified character file.
- Old schema 1 files remain readable. Explicit visibility always wins; otherwise `enabled=false` migrates to Disabled, `menuHide=false` to Always, and default Auto-Hide is used.
- Existing .bak/.tmp/.invalid protection from 7.0 is retained. The first save of a schema 1 file produces a schema 2 file and preserves the old valid file as .bak.
- Legacy CombatHUD, SpellHUD and DebuffHUD preference files are deliberately NOT moved, rewritten, or deleted: the legacy engines still read them directly. Migrating them without adapting all three engines would risk lost settings.
- Tracking, rendering, pet logic, and packet handlers are unchanged.
- Test on an existing character with saved preferences, and ideally on a separate test character with a fresh config. Do not delete any legacy files.
- No Lua runtime or HorizonXI validation performed in this environment.
