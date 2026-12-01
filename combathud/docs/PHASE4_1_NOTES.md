# CombatHUD Phase 4.1 (0.4.1-dev)

Experimental integrated spell preferences. /hud config now contains Combat and Spells tabs. Spell settings: four tracking modes, per-job sticky, ordering and before/after preferences. Either eligible job can enable a spell. No separate /spellhud commands are exposed by the master dispatcher. Legacy SpellHUD per-character file is reused to preserve prior sticky pins.

**Limitations**: Spell before/after spacing and manual ordering are persisted but not yet applied to rolling render layout; existing rolling spell recency priority is retained. Legacy pinned spells remain in effect unless unpinned in the old standalone settings file; new sticky choices are additive. /hud show/hide still only save a flag (legacy displays not hidden). /hud debug is not implemented. Debuff module remains a placeholder. The legacy combat engine still contains its own internal command registration but master help no longer forwards those commands.

This build is not game-tested. Back up your Phase 4.0 addon and configuration files before replacing.
