# CombatHUD Phase 9.0 — Configuration Consolidation (v0.9.0-dev)

- Schema 3 stores visibility and all engine preferences in one character-specific CombatHUD Lua file, with backup and temporary-file validation.
- Imports legacy ability ordering, spacing, role rules, ignored flags, ability/pet/roll/debuff positions and spell settings. Current unified visibility takes precedence; legacy combat visibility is fallback only. Original LuAshitaCast and SpellHUD files are read-only.
- Legacy ignore flags and spell pins are converted by the respective engines when first loaded; explicit modern rules win. No recurring legacy file reads after schema 3 migration.
- Engine instances restart on character changes to avoid stale cached positions and rules. Writes are guarded against character mismatch.
- No intended gameplay or visual changes. Diagnostic log output remains separate.
- Offline tests: all Lua files parsed with Lua 5.4; settings manager tested with actual three character archives and a fresh character, reload, isolation, backup recovery and unchanged legacy files. Ashita/LuaJIT runtime and live engine behavior not tested.
- Install over 8.5 after backing up addon and configuration directories. Load/status message: Phase 9.0 - Configuration Consolidation (v0.9.0-dev). Keep old config files for rollback. To roll back, restore the pre-upgrade CombatHUD config folder as well as the 8.5 addon.
