# Phase 9.2.1 — Experimental Visual Foundation (0.9.2.1-dev)

- Centralized native font and panel styling in core/appearance.lua, shared by combat, spells, debuffs, pet and roll panels.
- Refined theme: translucent dark blue-grey, one-pixel muted silver-blue edges, warm off-white normal text, regular 13px Consolas and 20px row spacing. Retains monospaced alignment and existing window widths and anchors.
- External status rows inherit shared font and panel styling; existing status colors retained pending palette phase.
- No intentional tracking, ordering, timer, settings schema or visibility policy changes. No bars, gradients, icons, new headers, enemy filtering or appearance controls yet.
- Phase 9.1 remains authoritative and unchanged. This is an experimental branch, not moderator-approved.

## Live validation
1. Load/reload: confirm v0.9.2.1-dev message and no errors.
2. Inspect combat, spell, debuff, pet and roll panels for text legibility, borders, alignment, clipping and contrast against bright/dark scenery.
3. Shift-drag each panel, reload, verify positions and dynamic height; check menu auto-hide, global hide/show and module toggles, including no orphan borders on unload or character switch.
4. Verify external WAR/BLM rows, multi-enemy debuffs and existing short codes, PUP and BST displays, and existing configuration/ordering.
5. Compare frame rate with Phase 9.1; verify no regression in timers or tracking.

Offline syntax and shared primitive lifecycle mock checks are not substitutes for Ashita/HorizonXI testing. Attribution and license audit remains required before public release.
