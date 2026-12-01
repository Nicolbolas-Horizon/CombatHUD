CombatHUD v0.4.3-dev — Experimental

Changes:
- SpellHUD now sorts displayed spell rows by per-job configured order, prioritizing eligible main-job rules then subjob rules. Separate pinned and active-status sections remain.
- Added Top and Bottom alongside Up and Down in the Spells configuration.
- Removed legacy v1.6.0 Beta 13 startup announcement and legacy spell adapter startup/shutdown messages.
- Updated master version to 0.4.3-dev.

Known limitations:
- Display order for unconfigured spells is alphabetical rather than newest-first; test whether this is preferable.
- Shared-spell main/sub ordering should be tested in game.
- Legacy debug/help messages triggered by specific commands may remain.
- This is not an in-game-tested build. Keep your known-good backup.
