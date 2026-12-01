# Phase 8.3 - PUP Experimental (0.8.3-dev)
- Own-character maneuver overload chance chat reports are authoritative, including replacement maneuvers.
- Independent per-element decay: 1 percentage point per 3 elapsed wall-clock seconds; provisional zero floor. Unknown values show -- until observed.
- Main ability status column shows xN / N%; remove duplicate elemental rows from pet panel. Shared maneuver recast retained.
- Overload buff is authoritative; estimated duration is reported chance in seconds when a report is within 5 seconds of buff onset. Unknown duration displays ACTIVE. Countdown never clears the buff display.
- Isolate legacy module metadata so master version/description survive module startup; /hud status also reports version.
- Global hiding retains tracking while combat module is running. Disabling module or reloading loses samples; pet/zoning reset behavior not yet calibrated. In-game validation required.
