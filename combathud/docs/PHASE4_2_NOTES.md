# CombatHUD Phase 4.2 (v0.4.2-dev)

- Filter Trust NPC magic from per-job spell configuration by limiting the catalog to spell IDs 1..895 (provisional HorizonXI classification; please check other jobs).
- Migrate legacy sticky pins to per-job rules only when a job/spell has no explicit rule; clear legacy sticky entries and save the new format so checkbox controls are authoritative.
- Remove Before/After spell controls; retain ordering.
- Silence obsolete combat/spell startup announcements and module initialization chatter; one master version announcement remains.
- Preserve existing combat and pet logic.

Caution: Source review and ZIP validation only. No HorizonXI execution. Spell IDs and client resource classifications may vary; verify the WAR list and Trust exclusion in game.
