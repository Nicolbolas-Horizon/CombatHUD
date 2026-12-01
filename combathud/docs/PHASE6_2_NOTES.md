CombatHUD Phase 6.2 experimental

Changes:
- Pet and COR roll auxiliary panels no longer draw empty background squares when their row lists are empty. This includes job changes to ineligible combinations.
- Spell Auto-Hide now respects the same blocking game-menu detection used by CombatHUD, while preserving the no-usable-spells eligibility check and existing empty-list check.
- Disabled/Always Visible behaviour otherwise unchanged.
- Tracking engines, packet handlers, and configuration commands unchanged.

Test in game: no empty pet or roll boxes on WAR/MNK; job swaps; Spell Auto-Hide vs Always with menus open/closed; pet abilities and debuffs in combat.

Archive verification does not establish runtime compatibility.
