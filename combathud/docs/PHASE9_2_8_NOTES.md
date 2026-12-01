# Phase 9.2.8 — Experimental Profiling and Targeted Optimization (0.9.2.8-dev)
Baseline: exact Phase 9.2.7 experimental archive. Phase 9.1 moderator submission unchanged.
- Cache successful native font setter values across all three engines; preserve native objects and existing allocation.
- Spell refresh shares one buff snapshot and per-spell recast samples within each render pass.
- Skip empty animation loops and duration polling when neither consumer module runs.
- /hud perf start and /hud perf stop retain original summary and add core, combat, spells, debuffs, animation and UI CPU sections plus font setter checks/writes. Sections include profiling overhead; not GPU or packet timings. Combat includes pet/COR.
- No Low Impact Mode, no timing cadence or settings schema changes. No inactivity cleanup introduced without evidence.
- Validate normal functionality on primary PC; repeat enabled/disabled/enabled benchmark on low-performance PC with comparable workloads. Compare FPS, CPU/frame, sections, font writes and primitive count. Live Ashita validation pending.
