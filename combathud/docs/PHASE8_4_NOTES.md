# Phase 8.4 — PUP Experimental (0.8.4-dev)
Based on Phase 8.3, with user-reported successful testing of other functionality.
- Move elemental maneuvers out of main abilities into the pet panel, after pet commands and identity, with a blank separator.
- Shared Maneuver timer uses the maximum of actual recast ticks and estimated overload seconds converted to ticks. Active overload never displays READY; unknown/expired estimates display BLOCKED when no recast remains.
- Eight elemental rows show active counts and independently decaying server-calibrated percentages, with no individual recasts. Unobserved values remain --.
- Preserve Phase 8.3 tracking assumptions and all other modules.
- Version, description, load and status messages updated. In-game layout and timing require testing.
