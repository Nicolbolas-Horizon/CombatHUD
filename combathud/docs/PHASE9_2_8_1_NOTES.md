# Phase 9.2.8.1 — Experimental Spell Engine Optimization (0.9.2.8.1-dev)
Baseline: exact Phase 9.2.8 archive. Moderator submission 9.1 unchanged.
- Cache spell policy and sort keys by job/level and character/rule revision.
- Scan only configured sticky candidates, checking missing learned pins once per second and immediately after context changes.
- Preserve 50 ms spell refresh, recast and buff snapshots, smooth animation, diagnostics and settings schema.
- Hide surplus font rows when maximum rows is reduced.
- No Low Impact Mode. Live Ashita and performance validation pending.
Validation: primary PC job/level changes, sticky and mode/order edits, casting/buffs/recasts, row limit, diagnostics. Low-performance PC BLM/RDM enabled/disabled/re-enabled samples. Other jobs profile after improvement confirmed.
