# CombatHUD v0.3.1-dev — Phase 3.1 experimental

This build preserves the Phase 3 combat tracking engine and migrates its ability configuration into `/hud config`.

- All 18 job tabs, tracking cycle Always → Main Only → Sub Only → Never, Before/After and Up/Down controls.
- Per-character role rules saved separately as `_CombatHUD_RoleRules.lua`; existing ignored abilities, ordering and spacing settings remain intact.
- An eligible job may enable tracking regardless of another job setting Never. Entries shared by both roles appear only once.
- Legacy standalone ability configuration popup no longer renders.
- Existing global `/hud ignore` settings continue to apply; clear old ignores if testing a rule that appears not to enable an ability.
- Special pet/COR panels retain legacy handling; role rules are first integrated into the primary ability panel, NIN spells and Shadows. This is a scoped experimental step, not full role filtering of every specialized panel.
- Existing role-unknown abilities are treated as main-job abilities. Some resource-discovered abilities may require ownership mapping refinement.
- No game-side tests performed. Keep the Phase 3 working backup.

Test: load, open /hud config, change WAR/MNK rules, switch main/sub jobs, check Never/Always combinations, order and spacing, unload/reload and verify persistence.
