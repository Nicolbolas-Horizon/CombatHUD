# Phase 9.2.8.2 — Experimental Duration and PUP Refinements (0.9.2.8.2-dev)

Experimental successor to 9.2.8.1 only. Phase 9.1 remains the authoritative moderator submission. Low Impact Mode is excluded by user decision.

- Shared active-effect duration references now follow buff ID rather than exact raw expiration timestamp. Authoritative remaining time is still sampled once per second. Extensions exceeding two seconds relative to predicted remaining time are treated as refreshes; smaller corrections retain the reference. A present icon with an invalid timer retains its reference but does not display a fabricated duration. Successful snapshots without the icon remove its record. Duplicate IDs use the longest valid remaining duration. Near-immediate refreshes and large timer corrections cannot always be distinguished by snapshots alone.
- PUP observer now runs at most every 250 ms, scanning the buff list once and caching resource names. Pet rows reuse counts. Chat-based overload calibration, decay and visibility rules are unchanged. Short transitions between samples may be missed; verify in game.
- Appearance: default-on elemental maneuver override, eight independent colours, existing curated/advanced selectors, restore elemental defaults. Presets preserve choices; full appearance reset restores defaults. Names and indicators use elemental colours; percentage retains previous semantic row colour. Shared maneuver timer and overload state retain existing colours. No additional primitives or polling.

## Targeted validation (primary computer unless specified)
- Confirm load/version 0.9.2.8.2-dev; existing preferences preserved.
- WAR/SAM and BLM/RDM: unrelated buffs, attacks, resting, simultaneous effects; no spurious underline reset. Genuine refresh, expiration, removal, reapplication, cooldown background and animation remain correct.
- PUP: all eight colours, override off/on, curated/advanced selection, preset changes, save/reload, light preset readability; maneuver counts, shared recast, overload, decay, row retention, job changes. Repeat 60–90 second PUP performance sample on primary computer; compare with 0.736 ms/frame baseline.
- COR duration and other pet jobs smoke test; no new primitives expected (597 with same configuration).

Offline checks are not a substitute for Ashita/HorizonXI runtime validation. No live tests performed by developer.
