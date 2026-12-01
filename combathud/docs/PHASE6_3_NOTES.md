# CombatHUD Phase 6.3 experimental

Based on validated Phase 6.2, targeted corrections only:
- DebuffHUD always displays when empty; auto hides only for game menus/chat; always ignores menu/chat.
- Pet auxiliary panel reads Pet visibility rather than Combat visibility, while preserving eligibility gating.
- COR roll auxiliary panel continues following Combat visibility.
- SpellHUD and primary Combat tracking/rendering untouched.

Test: Debuff empty under Auto and Always; open menu/chat in each; pet-capable job Pet Auto and Always with menu; job without pet; COR roll; debuff packets in combat; global hide/show; reload.

Archive integrity validated, not compiled or tested in HorizonXI.
