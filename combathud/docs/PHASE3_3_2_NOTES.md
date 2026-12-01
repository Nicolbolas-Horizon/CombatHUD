# CombatHUD v0.3.3.2-dev — Tame compatibility fix

Based on the in-game comparison of v0.3.3 and v0.3.3.1, Tame appears to be located below the existing 0x200 ability resource cutoff.

The existing 0x200–0x5FF normal ability scan remains unchanged. A separate, narrowly restricted 0x000–0x1FF scan now adds **only** an available resource with the exact name `Tame`. Weapon skills are not added from that lower range.

This is a targeted compatibility exception, not a verified general classification of job abilities. The exact resource ID has not been confirmed and should be investigated before replacing the exception with a general classification mechanism.

## Tests
1. BST main: Tame appears in configuration and the HUD when enabled.
2. Weapon skills remain absent from the ability configuration and HUD.
3. Tame Never hides it; Always restores it.
4. BST/SMN, WAR/BST and SMN main/sub Pet HUD behavior remains unchanged.
5. Settings persist after reload.

PUP testing remains deferred. This build has not been executed inside HorizonXI.
