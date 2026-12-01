# Phase 9.2.6 — Experimental Debuff Presentation (0.9.2.6-dev)
Baseline: exact Phase 9.2.5 archive. Phase 9.1 moderator submission unchanged.
- Appearance opens on configuration opening; Debuffs tab adds saved row limit, pulse and code controls.
- Default 12 total rows, range 4–44, full capacity 44. Hidden effects remain tracked; footer counts omitted effects. Current target first, then early-expiration groups, then urgent groups, then name/ID. Early effects first within groups.
- Estimated enemy effect duration underline; gentle background pulse at <=10 seconds, stronger early-expiration pulse during existing three-second hold. Pulse can be disabled; ENDED text remains.
- Two fixed pools of 44 primitives; no allocation in rendering. Existing packet tracking unchanged.
- Live validation required: grouping, truncation, early expiration, pulse layering, scaling, hiding, unload and performance. Enemy durations remain estimates. Full capacity is not unlimited.
