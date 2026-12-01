# Phase 8.5 — PUP Experimental (0.8.5-dev)
Based on user-tested Phase 8.4. Display-only refinements:
- Shorten maneuver rows from 42 to 37 monospaced characters; move both count and right-aligned timer/risk columns left. Existing pet background width retained.
- Show only active or positive-risk elements, retaining previously visible rows for 10 seconds after both clear. Unknown risk remains -- and is treated as no known risk for visibility only.
- Sort descending by risk, unknown last, alphabetical ties. Track visibility while panel hidden; clear on leaving PUP.
- Shared timer and overload model unchanged; existing dynamic background height retained.
- Update master version, description, status and load messages. In-game alignment still needs verification.
