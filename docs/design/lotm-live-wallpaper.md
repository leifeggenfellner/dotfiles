# Above the Gray Fog: LoTM's live wallpaper

Status: **in progress**. P0 (plates and the login draw, D-096, #103) is
done; next is P1 (#104). Tracking issue: #100. The interactive prototype
is `docs/design/prototypes/lotm-plates.html` (open it in a browser from
the repo; it needs WebGL). The proposal is published as a private
artifact: https://claude.ai/artifact/B4NKUjMoP9iFXC3yRGMyRW

When a phase lands, its decision goes into
`docs/architecture/DECISIONS.md` as the next free D-number, it gets a
ROADMAP phase entry, and this brief links to both.

## Direction (approved 2026-12-07)

Two paintings of the palace above the gray fog are the wallpaper, and the
shell adds only what a still image can't: fog that moves, light that
breathes, a storm that turns. The shell draws no scenery of its own and
puts no workspace markers in the scene (the bar already shows them).

- **The hall** (`hall.jpg`, drawn 4 times in 5): the Tarot Club's
  meeting hall, broken pillars, the table and seat, a slit of light far
  beyond. Motion: fog banks over the painted clouds at the sides and
  across the floor; the doorway light breathes, with faint shafts through
  the haze; the ember-lit pillar edges glow with it; a few motes rise.
- **The vortex** (`vortex.jpg`, 1 in 5): the palace at the eye of a fog
  storm, in its own green. Motion: the storm turns around the castle on a
  looping flow map (the castle stays still); the gate light breathes; the
  red sparks flicker. Its scene tints follow the painting; the chrome
  stays gold (one-gold rule, D-079).
- Pointer: on a bare workspace the near fog thins around it. Nothing else
  reacts.
- Rejected: a procedural hall drawn as SVG (table and chair silhouettes)
  with workspace chairs and notification stars (first draft; the user
  found the drawn geometry wrong and the markers redundant). Tingen
  rooftops, Utopia (kept for the Vigil screensaver) and an abstract spirit
  vision were also considered.

Images 1, 2, 5, 6 and 7 the user supplied (emblem, Fool card, Fool
panorama, Tarot Club poster, title logo) are not part of this work. The
emblem may become a traced gold seal later, wherever it fits.

## Phases

### P0: plates and the login draw (#103) ✅

- Sources and recipe in `modules/rice/themes/lotm/assets/wallpapers/src/`:
  Real-ESRGAN x4plus, a 16:10 crop (the hall's crop drops a vertical
  watermark), 2560×1600 JPEG. The upscaler needs a Vulkan GPU, so the
  plates are committed, like the sound renders. A lost GPU device exits 0
  and leaves black tiles; the recipe treats any "failed" in its log as an
  error and uses 128 px tiles.
- `CREDITS.md` beside the wallpapers: rights holders, personal
  non-commercial use, removal on request.
- `assets.wallpaperWeights` (D-096) and the weighted first-login-after-boot
  draw in `wallpaper-restore`. Simulated over 1000 boots: 805 hall, 195
  vortex.

### P1: shader spike and budget (#104)

Port the prototype to GLSL 440 as `plate.frag`; settle the motion-map
format (R fog, G light, B swirl) and produce both maps from a committed
recipe. The overlay draws only moving layers over awww's still, at half
resolution and 30 fps; only the vortex resamples the plate, inside a ring
around the castle. Measure on shitbox with the S0 method (render-engine
time from `/proc/<pid>/fdinfo`); gate about 5 %.

### P2: the `plate` scene kind (#105)

Amend D-094: `kind = "plate"` with a `plates` list (still, motion map,
tints, optional focus). The scene for a screen is the plate whose still
matches the persisted wallpaper (`~/.config/wallpaper/current`), and no
scene otherwise, so a hand-picked fan-art wallpaper simply stays still.
`components/effects/Plate.qml`, picked by kind in `WallpaperScene`. The
vortex's greens become named colour tokens (L-005).

### P3: ambient, sky presets and lock (#106)

`AmbientController` hides LoTM's fog band, embers and rain where a plate
runs and keeps the vignette. The Crimson Moon tints the scene's fog and
light; real fog thickens it. The lock host lends `plate` (D-095). Reduced
motion, battery and fullscreen hold the still under the existing policy.
