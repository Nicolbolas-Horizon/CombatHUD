# Phase 9.2.7 — Experimental Performance Optimization (0.9.2.7-dev)
Baseline: exact Phase 9.2.6 archive. Phase 9.1 moderator submission unchanged.
- Interpolate cooldown and active duration widths from cached samples using Ashita's millisecond clock, up to 30 Hz, with pixel-level native update caching. Only visible animated rows enter the animation set. Static graphics are not animated.
- Main, pet/COR, debuff and spell refreshes use time-based scheduling (250/250/250/50 ms); pet transition bursts retained. Status polling remains unchanged.
- Cache panel visibility and color writes. Fixed graphical pools retained; no evidence yet justifies reallocating or inactivity cleanup.
- /hud perf start and /hud perf stop report elapsed time, frame count, render CPU time (os.clock), animation ticks, row checks, animation-only native writes, and pooled primitive count. Diagnostics opt-in; not a full FPS benchmark or total native call count.
- Low Impact Mode deferred until comparative performance review. No new settings schema.
- Existing observed-max bar denominator and coarse source timestamps retained; interpolation can correct at sample boundaries. Debuff pulse cadence unchanged.
- Validate all bars, hiding/unloading, job/zone transitions, and compare both computers. Extended stability and resource optimization decisions pending live measurements.
