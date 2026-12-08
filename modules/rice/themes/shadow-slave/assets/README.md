# Sunless Assets

Role directories, per the theme-manifest contract.

- `icons/core.svg`: the workspace core disc (white flame).
- `wallpapers/`: globbed into the manifest at build (D-019). SVGs here are
  rendered to 3840 px PNGs by the build (D-093); commit only the SVG.
  `soul_sea.svg` is the still Soul Sea and matches `soul-sea.frag` at
  rest (horizon 0.40, sun radius 0.085, core ring 0.205, tilt 0.30).
- `runes/`: the twenty Spell runes, one stroke SVG each on the 10 x 16
  grid (viewBox `-1 -1 12 18`, 1.35 stroke, square caps, mitred joins,
  r 1.1 cores). The build turns them into the "Sunless Runes" font in
  file order, U+E000..U+E013 (D-099). Commit strokes, never outlines;
  a new rune goes at the end so existing code points keep their glyph.

Image credits: none yet. Everything here is original geometry.
