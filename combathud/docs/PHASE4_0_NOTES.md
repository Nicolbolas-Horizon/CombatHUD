CombatHUD v0.4.0-dev — Phase 4.0 initial SpellHUD integration

Source: validated CombatHUD Phase 3.3.5 plus exact uploaded SpellHUD v0.3.3 source.
One master /addon load combathud. The SpellHUD legacy engine is sandboxed and its events dispatched by master.
Supported: existing SpellHUD rolling spell display, sticky pin/unpin, active buff labels, cast packet tracking, Shift-drag, per-character legacy SpellHUD settings, module enable/disable.
Commands: /spellhud pin <spell> | unpin <spell> | max <10-40> | list | debug <spell>.
No standalone spellhud addon should be loaded simultaneously (duplicate fonts/events).
IMPORTANT: This is the initial integration only. Unified 18-job spell settings, OR logic, and job-specific sticky are NOT implemented; those need Phase 4.1 after in-game validation.
Potential integration risk: legacy SpellHUD uses the same Shift+drag mouse events as combat. Test for interference.
Settings remain at config/addons/spellhud/<character>.lua for now; do not delete.
Testing: startup; spell casts and recasts; sticky pin/unpin; active buff; module toggle; reload persistence; combat regressions; unload/reload.
No in-game execution has been performed.
