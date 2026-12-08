# Sunless Assets

Role directories, per the theme-manifest contract.

- `icons/core.svg`: the workspace core disc (white flame).
- `wallpapers/`: globbed into the manifest at build (D-019). SVGs here are
  rendered to 3840 px PNGs by the build (D-093); commit only the SVG.
  `soul_sea.svg` is the still Soul Sea and matches `soul-sea.frag` at
  rest (horizon 0.40, sun radius 0.085, core ring 0.205, tilt 0.30); the
  live scene plays only over it (D-104). `crimson_spire.svg` (S6) is
  written by `src/stills.py` (seeded; rerun it after an edit, never
  hand-edit the SVG).
- `cursor/`: the cursor shapes (S8, D-106), written by
  `src/cursors.py`; rerun it after an edit, never hand-edit the SVGs.
  Ash outlined in black, a white-flame point at every hotspot.
- `sounds/`: the cue set (S9, D-107), rendered from the sox recipes
  in `sounds/src` (`nix shell nixpkgs#sox -c ./render-all.sh`). Commit
  the recipe and the result together.
- `boot/`: the boot splash sigil and fonts (D-102), see its README.
- `art/`: kept images not used by the theme yet (credits in
  `art/CREDITS.md`). The Chained Isles island waits for a feature.

Image credits: `art/CREDITS.md`. Everything else here is original
geometry.
