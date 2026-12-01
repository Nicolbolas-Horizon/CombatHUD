# Phase 6.1: session-only global visibility correction

- `/hud hide` and `/hud show` control session-only visibility. Neither command persists global hidden state.
- Legacy `hidden = true` values from Phase 6.0 settings files are ignored when loading a character.
- Settings serialization no longer writes `hidden`.
- Module startup now derives enablement from the three-way visibility setting alone, avoiding disagreement with the old module `enabled` flag.
- `/hud`, `/combathud`, and their `config` forms still open the unified menu.
- Existing Combat, Spell, Debuff and Pet rendering implementations are unchanged.

## Regression tests
1. Load addon without running `/hud show`: DebuffHUD (Always) should be visible.
2. `/hud hide`, then `/hud show`: all configured components disappear and return.
3. `/hud hide`, then reload: components return without `/hud show`.
4. Change visibility modes and reload: per-character choices persist.
5. Check all Combat, Pet, Spell, and Debuff tracking still work.

ZIP and source checks cannot substitute for live HorizonXI validation.
