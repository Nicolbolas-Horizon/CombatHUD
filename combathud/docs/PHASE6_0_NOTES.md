# CombatHUD Phase 6.0 experimental

Combines Phase 5.1 command aliases and Phase 6 visibility settings.

- `/hud`, `/combathud`, and either `config` variant open (do not toggle) the unified configuration.
- Per-character visibility modes for Combat, Pet, Spells, Debuffs: Disabled / Auto-Hide / Always Visible.
- Debuffs default Always Visible, showing `No confirmed debuffs observed` when empty.
- Global `/hud hide` and `/hud show` now stop/restart module engines; unlike Phase 5 they are no longer no-op flags.
- Migrates previous disabled modules to Disabled visibility.
- SpellHUD still hides for job pairs with no usable learned spells even in Always Visible mode.

Experimental caveats: Combat's legacy menu AutoHide behaviour remains in place, and the Pet HUD empty state may be only a background until a pet is active. Switching global visibility restarts engines and should be tested for preserving module state. This is not a final Phase 6 sign-off.
