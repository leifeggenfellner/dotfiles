# Above the Gray Fog: LoTM's live wallpaper

Status: **in progress**. P0 (plates and the login draw, D-096, #103) and
the P1 spike (#104) are done; next is P2 (#105). Tracking issue: #100. The interactive prototype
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

### P1: shader spike and budget (#104) ✅

Port the prototype to GLSL 440 as `plate.frag`; settle the motion-map
format and produce both maps from a committed recipe; measure.

#### P1 results (2026-12-07, shitbox) — passed

**Shader.** `components/effects/shaders/plate.frag` is one generic
shader: nothing in it names the hall or the vortex. Per plate it takes
the still, the motion map, a light source (`lightAt`), a swirl centre
(`centre`), a shafts strength (0..1) and two tints. It outputs
premultiplied colour over awww's still and is fully transparent where
nothing moves. The plate covers the screen the way awww's default crop
does (fill, centred), so the two line up on any aspect ratio. A uniform
named `focus` collides with `Item.focus` (FINAL) in QML; hence `lightAt`.

**Motion maps.** `wallpapers/motion/<plate>.png`, 640×400 RGB, from
`wallpapers/src/motion.py` (numpy + Pillow): R fog, G light, B swirl. No
alpha, since Qt premultiplies it on load and would corrupt the other
channels. The light channel comes from the plate's warm highlights and
red sparks plus a glow at the light source; fog and swirl are analytic
regions. The folder is a subdirectory, so the wallpaper glob never lists
the maps.

**Budget.** Measured in a headless sway (`WLR_RENDERER=gles2`) on the
real GPU, so the live desktop was untouched: render-engine time of the
Quickshell process from `/proc/<pid>/fdinfo` over 20 s, 30 fps, one
1920×1200 output. The headless numbers run 2–3× above live ones, so
Soul Sea was measured in the same harness as the yardstick (it held
~2.5–4 % live).

| Scene | Render scale | GPU render | vs Soul Sea |
|---|---|---|---|
| Soul Sea (yardstick) | 0.5 | 8.1–8.4 % | 1.0× |
| Hall, five fog octaves | 0.5 | 11.5 % | 1.4× |
| Hall, five fog octaves | 1.0 | 29.7 % | — |
| Vortex, five octaves | 0.5 | 9.0 % | 1.1× |
| Vortex, five octaves | 1.0 | 18.0 % | — |
| **Hall, 4 + 3 octaves** | **0.5** | **9.1 %** | **1.09×** |
| **Vortex, 4 + 3 octaves** | **0.5** | **8.2 %** | **0.99×** |

CPU stayed at 2.3–2.7 % for every scene, Soul Sea included (the 30 fps
property updates). The fog body now uses four octaves and its warp three,
and the shafts' modulation is plain noise; the difference is not visible
at half resolution. Full resolution costs about 2–3× more and is not
needed: the vortex's swirl ring is a little soft at half resolution, but
it is cloud. Projected live cost: about 2.7–4.4 %, inside the gate
Soul Sea passed.

Not yet measured live on eDP-1: P2 runs the real component on the
desktop and repeats the measurement there before it ships.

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
