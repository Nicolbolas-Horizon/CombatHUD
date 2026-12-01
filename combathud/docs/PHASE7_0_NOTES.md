# Phase 7.0 experimental — configuration safety

Base: validated Phase 6.3 archive. Tracking engines unchanged.

Changes:
- Unified settings carry schemaVersion=1 for future migration.
- Writes unified character settings to a temporary file and validates it before replacing the saved version.
- Keeps a .bak copy of the last valid unified settings on successful replacement.
- Recovers from .bak when the main unified settings file fails to load.
- Preserves unreadable original settings as .invalid rather than overwriting them.
- Correctly migrates legacy enabled=false when a visibility setting is missing, without overriding an explicit visibility choice.
- Fixes version labels and updates visibility explanation in configuration UI.

Scope limitation: Combat/Spell/Debuff engines still own their historical LuAshitaCast and SpellHUD preference files. This build does NOT migrate or delete those files. A full data-file consolidation must be separately designed and tested with real character configs. Personal gear-state indicators also remain deferred pending latest job profiles.

Test: reload, change and persist all four visibility settings; verify role/sticky/order/position settings; character switch; global hide session reset; verify .bak after two saves; simulate corrupted primary only after backing it up; verify all HUD tracking.
