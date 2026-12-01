# CombatHUD v0.4.5-dev — Phase 4.5

Based on the verified Phase 4.4 package.

- The master command handler no longer prints help for a bare `/hud` or an unknown `/hud ...` command. Only `/hud help` prints the list. This is a targeted guard against unsolicited help lines during main-job changes; it does not claim to identify which external script issues the command.
- SpellHUD checks actual learned and level-eligible spells for the current main/subjob combination. When none exist, it hides the entire background and every font row.
- Eligibility is checked immediately when job or level changes, and again every 10 seconds so learning a new spell can restore the HUD.
- Existing spell tracking, sorting, pinning and combat engine were not intentionally changed.

## Tests
1. Switch to WAR main, then BLM main; expect no automatic help messages.
2. `/hud help` should print one command list.
3. WAR/MNK (no learned eligible spells) should have no SpellHUD background.
4. Switch to BLM/RDM with learned spells; SpellHUD should reappear.
5. Check spell cast, recast, sticky and active buff tracking, plus Combat/Pet HUD regression.
6. Check job changes and reloading.

Archive and Lua syntax were checked offline, but live Ashita/HorizonXI execution is unverified.
