# CombatHUD v0.3.3.3-dev — Tame resource diagnostic

This is a **diagnostic build**, not a claimed fix for Tame. It preserves the verified Phase 3.3.2 weapon-skill exclusion and pet handling.

## Test
1. Unload the experimental combathud addon, replace its folder, and reload.
2. On BST main job, verify Tame is visible in the native Job Abilities menu.
3. Run `/hudtameprobe` and copy the `[CombatHUD TameProbe]` chat lines.
4. Report whether Tame remains absent from CombatHUD configuration (expected until we identify the mismatch).

The command scans resource IDs 0..0x5FF **without modifying tracked abilities** and prints only resources whose English name contains `tame`, along with their numeric ID, `HasAbility(id)` result and recast timer. It also counts lower-range IDs that report available, without printing unrelated weapon skill names.

The results distinguish: no matching resource name, matching resource not marked available, or a match filtered elsewhere. This is not yet an exhaustive audit of every ability, and the printout may still require follow-up diagnostics.

PUP external validation remains deferred. The standalone play backup is untouched.
