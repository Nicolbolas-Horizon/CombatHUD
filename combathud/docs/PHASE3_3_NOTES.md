CombatHUD v0.3.3-dev — Phase 3.3 corrective candidate

Changes:
- Pet HUD now considers main and subjob pet command groups independently rather than selecting just one job.
- SMN subjob displays shared Blood Pact recasts even when individual pact resources are not reported in the ability list.
- BST Ready-move lookup is suppressed for a recognized SMN combination with an unmapped pet (e.g., Carbuncle/Ifrit).
- Old ignored-ability preferences are imported into missing job-role preferences once, instead of independently overriding modern configuration.
- /hud ignore and /hud track synchronize recognized catalogued abilities with role rules.
- Ability ID scan extended to include lower resource IDs (candidate fix for Tame; not yet proven).

Known limitations / validation:
- Not tested inside HorizonXI; SMN/BST subjob ability enumeration may still require client-specific pet-action API.
- Pet commands from subjobs depend on what HasAbility reports; only SMN shared cooldown labels have a fallback.
- Tame fix is provisional; if missing, please provide a diagnostic of available ability IDs.
- PUP remains deferred to an experienced PUP tester.
- Existing saved settings are not deleted. Keep the standalone play backup.

Suggested tests: BLM/SMN, BST/SMN with Carbuncle and Ifrit, WAR/BST, BST main, SMN main, Tame in BST menu versus HUD, config persistence, legacy ignore override, DRG.
