# Phase 9.2.4 — Experimental Palette and Bars (0.9.2.4-dev)
Based on validated 9.2.3; 9.1 remains authoritative.
- Six distinct presets, shared 24 text/border/bar swatches, 16 background swatches, expandable selection, advanced picker.
- Fixed two-pixel customizable borders; outline contrast follows background luminance.
- BST diamonds and PUP circles inherit row colour; spell active header uses heading colour.
- Preallocated cooldown primitives for main abilities, spells and pet commands; fractions use observed peak recast (approximate, especially after mid-cooldown load or recast modifiers). BST next charge uses existing period.
- Active underline implemented for tracked COR roll duration estimates only. Other ability/spell active durations are not reliably exposed by existing tracking; no fabricated duration bars.
- Live primitive layering, glyph support, performance and appearance require testing. Resource optimization deferred.
