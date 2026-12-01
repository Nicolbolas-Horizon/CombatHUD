# CombatHUD v0.3.2-dev — Phase 3.2 experimental

Changes relative to v0.3.1-dev:
- Two-hour ability UI cycles only Always/Never. Previously saved Main Only maps to Always; Sub Only maps to Never. Saved settings are not rewritten unless the user changes the control.
- Pet command routing uses main OR sub job rather than main job only, and respects the selected job's tracking rule.
- SMN/BST main-job Pet HUD logic is retained. SMN subjob Blood Pacts and BST subjob pet commands can now appear in Pet HUD when reported available by Ashita.
- DRG/PUP available pet commands are routed to a basic Pet HUD list with ability recasts; two-hour abilities remain in the main abilities HUD.
- DRG/PUP pet name displayed when reported by the game. No invented HP/timers.

Cautions:
- NOT tested in HorizonXI. In-game regression testing required, particularly subjob SMN/BST and DRG/PUP.
- Legacy BST Ready/Fight/Stay/Leave rows remain as before and may appear even when an individual command is disabled; this is not yet a full per-row migration.
- The legacy SMN shared Rage/Ward recast headings remain visible for SMN main even if all pacts are disabled; this preserves the original layout.
- The DRG/PUP pet command names are a conservative starting set; some commands may be absent or need classification corrections based on live resource data.
- Does not add a separate pet status engine or guarantee that a pet is currently summoned.

Install: unload experimental combathud, replace its addon folder with the combathud folder in this ZIP, then /addon load combathud. Keep standalone gameplay backup intact.
