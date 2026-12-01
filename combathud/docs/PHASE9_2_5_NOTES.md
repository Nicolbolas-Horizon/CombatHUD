# Phase 9.2.5 — Experimental Active Effects (0.9.2.5-dev)
Based on Phase 9.2.4. Phase 9.1 moderator submission unchanged.
- Shared client status clock, sampled once per second; mapped active ability and spell underlines. Indefinite or invalid timers have no underline. Observed duration maxima are used, including on reload; no standard duration database yet. COR tracking unchanged.
- High Contrast defaults, hide borders, single appearance scroll region.
- Pet indicators use preallocated primitive strips, dim inactive slots; verify alignment and performance. No font glyph dependency.
- Validate startup, timer refresh/removal/reload, all visibility modes, scaling, BST/PUP counts, and extended performance. Runtime not tested offline.
