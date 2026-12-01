# CombatHUD v0.3.3.5-dev — BST Tame routing correction

## Root cause
Phase 3.3.4 TameProbe showed Tame is available, tracked, and has resource ID 566, recast timer 99. The PetAbilityOwner function classified *every* BST ability with recast timer 99 as a pet command, although Leave and Tame share this timer. As a result, Tame was excluded from the main ability display and was not rendered as a BST pet command either.

## Fix
Use explicit normalized ability names for BST command routing. Explicit owner abilities (Tame, Charm, Gauge, Call Beast, Reward) remain in the main ability display. Recast timer fallback is allowed only for generic pet command names. Weapon-skill resource filtering, main/subjob Pet HUD routing, settings and diagnostic command are unchanged.

## Test on BST main job
1. Tame set Always appears in the main ability HUD, not the Pet HUD.
2. Tame set Never disappears from the main HUD.
3. Charm, Gauge, Reward, Call Beast appear in the main HUD when enabled.
4. Fight, Stay, Leave and Ready continue in BST Pet HUD.
5. No weapon skills appear in ability configuration or main HUD.
6. Test BST/SMN with Carbuncle or Ifrit, and BLM/SMN if practical.
7. Confirm saved settings and ordering remain intact.

This package has not been tested in HorizonXI. Do not replace the standalone gameplay backup.
