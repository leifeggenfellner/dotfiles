# Sunless: the Shadow Slave theme

Status: **in progress**. S0 (spike), S1 (foundation, D-093), S2 (live wallpaper, D-094) and S3 (lock, D-095) are done; next is S4. The direction was drafted and approved
by the user on 2026-12-03. Tracking epic: #96. The interactive prototype
is `docs/design/prototypes/sunless.html` (open it in a browser; the live
sea needs WebGL). The same page is published as a private artifact:
https://claude.ai/artifact/EsdJ3CFdVLrFHJWHv3dTBr

When a phase lands, its decision goes into
`docs/architecture/DECISIONS.md` as the next free D-number, it gets a
ROADMAP phase entry, and this brief links to both.

## Why

A third bundled theme beside Cyberpunk and LoTM, drawn from the web novel
*Shadow Slave*. It also tests the framework a third time. Cyberpunk
proved that a theme can be pure tokens, and LoTM proved deep theming
through settings, assets and plugins. Sunless adds the first **live
wallpaper scene** and a second themed lock variant. Both have to land as
generic runtime capabilities, never as `if theme == "shadow-slave"`.

## Direction (approved)

The desktop is the inside of Sunny's soul: **the Soul Sea**. It's a calm
dark sea under a black sun that gives no light, with seven Shadow Cores
circling it. Everything is shadow and ash. The only light on screen marks
where your attention is.

| Motif from the story | Its one job on the desktop |
|---|---|
| Soul Sea, the lonely black sun | Wallpaper, lock backdrop, the bar's ground |
| Seven Shadow Cores (and the seven classes, Beast to Titan) | Seven workspaces, drawn as cores; the active one is lit |
| The Nightmare Spell's bracketed runes | Diegetic labels and notifications, always beside the real value |
| Changing Star's white flame | The single accent: focus, active core, caret, cursor |
| Crimson Spire coral | Danger only: critical states, failed unlock, full-moon preset |
| Shadow Dance / Shadow Step | Motion: windows gather out of darkness; workspaces cut, not slide |

Rules that come with the direction:

- **One light.** Only the accent glows. Crimson is never decoration.
- **Diegetic labels sit beside real values** (existing design law). The
  Spell's voice is flavour, and "Wrong password" or "Caps Lock is on"
  is always written out.
- **Art is geometric and mostly typographic** (decided): discs, a
  horizon, rule lines, drawn as SVG in the repo. Where a phase needs a
  real image, the user sources it. The repo is public, so every sourced
  image needs a licence that allows redistribution (CC0, CC BY with
  attribution in the theme README, or the user's own). Official covers,
  manhwa panels and fan art stay out unless their artist grants that.
  Each phase lists the images it needs, so sourcing can start early.
- **Runes are random.** The password runes never encode the typed
  character.

### Decided on 2026-12-03

| Question | Answer |
|---|---|
| A new runtime-owned wallpaper scene with its own manifest key | Yes. Adding something new to the runtime is fine (S2) |
| A `sunless` lock variant on the shared lock host (D-084, D-091) | Yes (S3) |
| Ripples or parallax only | Ripples stay, but only on a bare workspace. When a window is open on that workspace, ripples stop |
| Lock on several monitors | As LoTM: the theme renders on one screen, and the others get the plain black lock surface (`ThemeLock.qml`) |
| Spike scope | One monitor first |
| Popouts | New: a particle "threads" field under an opaque veil behind the bar popouts (S5) |

### Decided by the user (second round, 2026-12-03)

| Question | Answer |
|---|---|
| Accent | **White flame.** Coral is reserved for danger |
| Display name | **Sunless** (package dir stays `shadow-slave`) |
| Radius | **Try `small = 0; medium = 0;` in S1**, fall back to 2 if a runtime component clips |
| Art | **Geometric and mostly typographic**: a disc, a horizon, rule lines. Where a real image is needed, the user sources it (see the licence rule below) |
| Rune set | **The original Spell runes** (S4); Elder Futhark is not used |
| Workspace names | **Start with the seven placeholders**; the user checks them against the novel before S6. **Kept as they are** (2026-12-08). |


## Design reference

### Tokens (draft manifest)

```nix
meta = { name = "shadow-slave"; displayName = "Sunless"; version = "0.1.0"; schemaVersion = 2; };

tokens.colors = {
  bg     = { base = "#0b0b0e"; mantle = "#08080b"; elevated = "#121217";
             sunken = "#060608"; surface1 = "#1a1a21"; surface2 = "#24242c"; };
  fg     = { primary = "#d8d5ce"; muted = "#8e8b93"; subtle = "#5b5962"; };
  accent = { primary = "#f4efe4"; secondary = "#b9b3a6"; tertiary = "#a3202f"; };
  state  = { ok = "#7e9a86"; warn = "#c2a15a"; danger = "#c7313f"; info = "#7f8fa8"; };
};
tokens.typography.families = {
  display = "Cormorant Garamond";        # nixpkgs: cormorant
  sans    = "IBM Plex Sans";             # nixpkgs: ibm-plex
  mono    = "JetBrainsMono Nerd Font";   # shared with the other themes
};
tokens.metrics.radius = { small = 0; medium = 0; large = 2; };
tokens.motion = {
  durations = { fast = 140; base = 220; slow = 380; overlay = 260; ceremonial = 900; };
  easings   = { standard = "OutCubic"; enter = "OutQuint"; exit = "InCubic"; emphasis = "OutExpo"; };
  intensity = "calm"; ambient = true;
  compositor = { windowsIn = "popin 96%"; windowsOut = "popin 98%";
                 workspaces = "fade"; layers = "fade"; borderFade = "off"; };
};
tokens.chrome.border = { active = [ "accent.primary" ]; angle = 0; };
tokens.effects.layers = [
  { type = "fog";      tint = "fg.subtle"; opacity = 0.06; speed = 0.4; band = "bottom"; }
  { type = "vignette"; tint = "bg.sunken"; opacity = 0.5; }
];
tokens.effects.presets = [
  { when = "fullMoon"; window = 1.5; tints.vignette = "accent.tertiary"; }
];
```

Contrast on `bg.base`: `fg.primary` 13.9:1, `fg.muted` 5.9:1.
`fg.subtle` is for hints and rune names only, never for values.

**Typography roles.** Cormorant Garamond italic is the Spell's voice.
Cormorant upright light is for the clock and headings. IBM Plex Sans
sets every real label and value. Mono is for rune names in uppercase
tracking and for numbers in tabular figures. None of these overlap with
LoTM's Cinzel and Inter.

**Workspaces.** There are seven, one per core. Start with these names
(decided); the user checks them against the novel before S6: Forgotten Shore, Dark City, Crimson Spire,
Chained Isles, Tomb of Ariel, Godgrave, Bastion.

**Shared seven-step scale.** Volume, brightness and battery meters use
seven segments. Each step is named by a human rank (Sleeper, Awakened,
Ascended, Transcendent, Supreme, Sacred, Divine) beside the
percentage.

### The Soul Sea scene

The scene is one fragment shader, used by both the desktop wallpaper
and the lock. `soul-sea.frag` in the prototype is the reference
implementation. These numbers come from it (uv space, origin bottom-left,
`m = pointer − 0.5`):

| Element | Value |
|---|---|
| Horizon | `hy = 0.40 − m.y·0.02` |
| Sun | centre `(0.5 + m.x·0.012, hy + 0.2 + m.y·0.006)`, radius 0.085 (height units), corona `exp(−o·32)·0.38 + exp(−o·7.5)·0.075`, breathing ±10 % over ~11 s |
| Core ring | 7 cores, radius 0.205, tilt `0.30 + m.y·0.22`, phase `+= dt·0.045` (×1.6 extra while spinning) and `+ m.x·0.7`; cores with `sin(a) > 0` pass behind the sun; size ×(1 − 0.3·sin a) |
| Sea | perspective `z = 1/(hy − y)`, world x `(x − 0.5)·aspect·z + m.x·0.035`; four swells k = 25/41/73/120, A = .020/.009/.004/.0018, speed .55/.8/1.1/1.5, each faded by `exp(−z·k·0.0012)` |
| Reflection | sample the sky at `(x + g.x·d·0.06, hy + d·max(0.15, 1 + g.y·0.35))`; fresnel 0.35 → 0.92 towards the horizon; ×0.7 |
| Ripples | ring buffer of 8 (world x, z, t0, strength); front speed 0.55/s, k = 48, life 7 s, `exp(−age·0.75)` decay; one per 170 ms of pointer travel over the sea |
| Pointer shadow | darken ×(1 − 0.42·hover) in an ellipse around the pointer, on the sea only |
| Finishing | horizon mist, vignette, 1.5/255 dither against banding in the darks |
| Inputs | `glow[7]` per core, `fail` (coral wash, decays ~2 s), `open` (unlock: ring collapses into the sun, corona flares, fade to black), accent |

Pointer easing is `1 − exp(−dt·3.2)`, and hover is `1 − exp(−dt·4)`.
When the pointer leaves, the target returns to the centre.

### The lock

The layout is centred on the scene:

- **Clock** inside the black sun: Cormorant light, about 3.5 % of the
  screen width, tabular figures.
- **Date** under the sun: mono, uppercase, 0.24em tracking.
- **Spell line** on the water: `[Sleeper: <name>] [The Dream Realm is waiting.]`.
- **Field:** a 1 px rule on the water, labelled "Password". The
  placeholder reads `[Speak your True Name.]`. The field holds the runes
  and an accent caret.
- **Message line** under the field.
- **Corners:** bottom left shows glances with rune labels (`[ESSENCE] 78%`
  etc.). Bottom right holds the power actions as they are today.

| State | What you see | Real text |
|---|---|---|
| Rest | Swell, slow ring, clock in the sun; motion stops after 30 s idle (as LoTM) | Time, date, "Password" |
| Typing | Each keystroke cuts a random rune and lights the next core | Rune count = length |
| Checking | Ring speeds up; a light runs round it | `[The Spell considers.]` |
| Refused | Coral wash; runes turn coral and blur away; three rings spread from the field | "Wrong password" |
| Caps Lock | Warning under the field, warn colour | "Caps Lock is on" |
| Unlocking | All cores light and fall into the sun; fade to black over 450 ms | None |
| Other monitors | The plain black lock surface, as LoTM does: `ThemeLock.qml` renders the theme only on the screen nearest the layout's centre (or `RICE_LOCK_OUTPUT`) | None |
| Reduced motion | One still frame; no ripples, pulses or rune animation; instant fade | All |

### Spell runes

**Superseded (D-100, 2026-12-08):** the user chose Elder Futhark, the
24 letters in Noto Sans Runic, to match the Spell as the series shows
it. The original set below shipped briefly as a font (D-099) and is kept
here for the record.

There are twenty original glyphs: straight strokes, square caps, mitred
joins, on a 10 × 16 grid with a 1.35-unit stroke. Some carry a filled
"shadow core" disc (r = 1.1), which is the set's signature. The source
paths, with viewBox `-1 -1 12 18` and cores as `[cx, cy]`:

| # | Path | Core |
|---|---|---|
| 01 | `M5 1V15M5 5L8.5 2.5M5 5L1.5 2.5` | 5,11 |
| 02 | `M2 1V15M2 3L8 7L2 11` | |
| 03 | `M5 1V15M1.5 6L8.5 10` | 5,3 |
| 04 | `M2 15V1L8 5V15` | |
| 05 | `M5 1V15M5 9L9 13M5 9L1 13` | |
| 06 | `M1.5 4L5 1L8.5 4M5 1V15M2.5 15H7.5` | |
| 07 | `M2 1L8 15M8 1L2 15` | 5,8 |
| 08 | `M5 1V15M5 6L8.5 9.5L5 13` | |
| 09 | `M2 1V15M8 1V15M2 8L8 5` | |
| 10 | `M5 1V8M5 8L1.5 15M5 8L8.5 15` | 5,4 |
| 11 | `M5 1V15M2 4L8 7M2 10L8 13` | |
| 12 | `M1.5 1L5 5L8.5 1M5 5V15` | 5,12 |
| 13 | `M5 1V15M5 1L9 5M5 15L1 11` | |
| 14 | `M2 1V12L5 15L8 12V1` | |
| 15 | `M5 1L8.5 5L5 9L1.5 5ZM5 9V15` | |
| 16 | `M8 1V15M8 4L2 1M8 10L2 7` | |
| 17 | `M5 1V15M2 6L5 8L8 6` | 5,13 |
| 18 | `M2 1L5 4L8 1M2 15L5 12L8 15M5 4V12` | |
| 19 | `M8 1L2 5.5L8 10L2 15` | |
| 20 | `M2 4V15M8 1V12M2 4L8 1M2 15L8 12` | |

**Typing behaviour.** Each new rune is drawn stroke by stroke over
260 ms in the accent colour with a bloom, then cools to `fg.primary`
over 900 ms. The rune index is random and never repeats the previous
one. Backspace removes the last rune and paste adds one rune per
character. On refusal the runes turn coral and blur out over 600 ms.
On unlock they flare in the accent.

## Architecture: where each piece lives

| Piece | Layer | Files (new unless marked) |
|---|---|---|
| Theme package | theme | `modules/rice/themes/shadow-slave/{_theme.nix,README.md,assets/}` |
| Legacy palette entry | Nix | `modules/rice/nix/_legacy-palettes.nix` (edit) |
| Manifest checks | Nix | `modules/rice/nix/_manifest-validation-check.nix` (edit) |
| Soul Sea shader | runtime (D-028) | `modules/rice/runtime/quickshell/components/effects/shaders/soul-sea.frag` |
| Scene component | runtime | `modules/rice/runtime/quickshell/components/effects/SoulSea.qml` |
| Desktop wallpaper surface | runtime | `modules/rice/runtime/quickshell/modules/wallpapers/WallpaperScene.qml`, wired in `shell.qml` |
| Scene policy (pause/resume) | runtime | `modules/rice/runtime/quickshell/modules/ambient/AmbientController.qml` (edit) |
| Scene manifest key + validation | Nix contract | `modules/rice/nix/_manifest-lib.nix`, `docs/architecture/contracts/theme-manifest.md` (edit) |
| Lock variant | theme | `modules/rice/themes/shadow-slave/lockscreen/sunless/{Main.qml,theme.conf}` |
| Lock variant wiring | Nix | `modules/rice/nix/shell.nix` (`rice-lock-screen`), `_manifest-lib.nix` `lockscreenVariants` (edit) |
| Popout threads field | runtime | `modules/rice/runtime/quickshell/components/effects/ThreadField.qml`, mounted by `modules/rice/runtime/quickshell/modules/bar/BarPopout.qml` (edit) |
| Rune font | Nix package | `pkgs/sunless-runes/` (fontforge build), sources in `modules/rice/themes/shadow-slave/assets/runes/*.svg` |

The boundary that matters: the **scene is a runtime capability selected
by data**. The theme says "soul-sea, seven cores, these tints". The
runtime owns the shader, the surface, the governor and the input
handling. If another theme wants a live scene later, it adds a new
`kind` to the runtime, not to a theme.

## Implementation plan

Each phase is one PR-sized change, pushed to main per the repo workflow.
Each one ends with the repo's definition of done: `rice-lint` clean,
`nix flake check` clean, a Sunless smoke test plus one other theme, a
ROADMAP entry, and a decision record when a contract changes.
Cyberpunk's and LoTM's manifests must evaluate byte-equivalent
throughout.

### S0 — Spike: a live scene on the background layer (throwaway)

Goal: answer the three unknowns before any theme work depends on them.
It runs on **one monitor first**: the scene is created only for the
screen named by `RICE_SCENE_OUTPUT`, or the focused one. Multi-monitor
cost is measured only after the single-screen numbers hold.

1. **Port the shader to Qt.** Translate the prototype to GLSL 440 for
   `qsb`: `#version 440`, a `std140` uniform block starting with
   `qt_Matrix` and `qt_Opacity`, and `qt_TexCoord0` in place of
   `gl_FragCoord`. Qt's `ShaderEffect` can't pass arrays from QML, so
   pack the data into vec4 properties: `rip0`…`rip7` and
   `glowA` (cores 0–3) / `glowB` (cores 4–6).
2. **Background surface.** Create a `PanelWindow` per screen
   (`Variants` over `Quickshell.screens`) with
   `WlrLayershell.layer: WlrLayer.Background`, namespace
   `rice-wallpaper`, all four anchors, `exclusionMode: ExclusionMode.Ignore` and keyboard
   focus none. Give it a `HoverHandler`, and check that it doesn't steal
   clicks Hyprland needs.
3. **Measure pointer delivery.** Find out where events arrive: an empty
   workspace, gaps between tiled windows, beside a floating window, and
   behind a fullscreen window.
4. **Measure cost** on shitbox, the daily-driver laptop (Intel Arc
   iGPU, battery). Use `intel_gpu_top` and `powertop`, pulled in with
   `nix shell` rather than added to the config. Compare full and
   half resolution (`layer.enabled` with `layer.textureSize` at half the
   screen size), 60 vs 30 fps (drive time from a 33 ms `Timer`, not
   `FrameAnimation`), and visible vs covered.

Exit criteria, written into the decision for S2:
- Pointer events arrive in gaps and on empty workspaces.
- A covered or paused scene costs nothing: no frames are requested.
- At half resolution and 30 fps, the visible scene stays under about
  5 % GPU busy on shitbox. If it doesn't, the fallback is parallax
  only with no ripples, then 20 fps, then a still frame. Record which
  one shipped.

#### S0 results (2026-12-04, shitbox, #97) — passed

Ran as a standalone Quickshell config beside the live shell, on eDP-1
(1920×1200). The shader is committed at
`modules/rice/runtime/quickshell/components/effects/shaders/soul-sea.frag`;
the spike QML itself was throwaway.

**Shader.** Ports to GLSL 440 as planned. Colours are uniforms (`ash`,
`accent`, `danger`) so S2 can feed token refs. One addition: the core
loop exits early for pixels further than `rr + 0.15` from the sun, where
core glow is below the dither floor. This cut full-resolution cost by
about a third with no visible change.

**Pointer delivery.**

| Where | Result |
|---|---|
| Empty workspace | Delivered; enter on first move, up to ~155 events/s |
| Beside a floating window | Delivered |
| Gaps between tiled windows | Never delivered: `extend_border_grab_area = 15` covers the 14 px gaps, so the window's resize zone owns the pointer |
| Behind fullscreen | Not delivered (covered) |

The gap result fits the decision that ripples run only on a bare
workspace, but it also means the sea won't lean towards the pointer while
windows are open. S2 accepts this.

`HoverHandler` re-sends the pointer position about 10 times a second
while the pointer is still. S2 should drive ripples from a `MouseArea`
with `hoverEnabled` and `acceptedButtons: Qt.NoButton`.

**Cost.** Measured as each process's share of the render engine, read
from `/proc/<pid>/fdinfo` (`drm-engine-render`), over 8 s with the scene
visible. `intel_gpu_top` needs root and only gives whole-GPU numbers.
GPU sleep (RC6) residency came from sysfs.

| Mode | Scene | Hyprland |
|---|---|---|
| None (LoTM shell only) | – | 12.1 % |
| Half resolution, 30 fps | **2.5 %** | 14.7 % |
| Half, 20 fps | 1.8 % | 15.7 % |
| Third, 30 fps | 2.1 % | 15.9 % |
| Full, 30 fps | 3.6 % | 15.1 % |
| Full, 60 fps | 6.3 % | 13.7 % |
| Paused | **0.00 %** | 15.4 % |

With the scene at half resolution and 30 fps, GPU sleep residency went
from 72.3 % to 69.5 %. Hyprland's figure moves about ±1.5 points from
run to run, so its compositing cost for the scene is roughly 1–3 points.

**Decision for S2:** half resolution at 30 fps is the default, and its
scene plus compositing cost (about 5 % in total) is within budget. No
fallback was needed. A paused scene stops its clock and requests no
frames. Below half resolution the saving is negligible, because fixed
per-frame cost dominates.

**Measurement pitfalls.** The first runs were wrong for two reasons.
First, the EC had clamped the MMIO PL1 back to 20 W after
`rapl-floor`'s window had closed, which held the GPU at about 100 MHz
(fixed: the floor now runs on a 1-minute timer). Second, an unrelated
CPU stress test was using the package budget. Before trusting a number,
check that `throttle_reason_pl1` is 0 and that load is low.

### S1 — Theme foundation (epic Phase A)

The theme exists, validates and can be switched to live, with tokens
only and a still wallpaper.

- Scaffold `themes/shadow-slave/`: `_theme.nix` with the tokens above,
  plus `palette.legacy`, `meta`, `fonts.packages = [ cormorant ibm-plex ]`,
  and `widgets.workspaces.settings` with seven entries (names, no
  icons yet). Add a README in the style of the Cyberpunk one.
- Add `shadow-slave` to `_legacy-palettes.nix` and to `themeDirs` in
  `_manifest-validation-check.nix`, including one negative case.
- Still wallpaper: `assets/wallpapers/soul_sea.svg`, the black sun over
  a ruled sea, rasterized by the build (D-011). It's the `awww` fallback
  and the lock image until S3.
- Leave out `preview.png`; the index derives a swatch (D-018).
- Settle the open decisions table above with the user and record it as
  a decision.

Validate:
- `nix flake check`.
- `rice switch` to sunless, back to lotm, then to cyberpunk on a live
  session.
- Confirm the bar, launcher, dashboard and control centre read
  correctly. Watch radius 0 and Cormorant metrics in the bar's 36 px.

### S2 — The live wallpaper scene (contract change)

- **Decision and contract.** Add an optional
  `assets.wallpaperScene = { kind = "soul-sea"; tints = { corona = "fg.primary"; core = "accent.primary"; danger = "accent.tertiary"; }; cores = 7; }`.
  Tints are token refs (L-005). `kind` comes from a closed list in
  `_manifest-lib.nix` (`[ "soul-sea" ]`). Update
  `contracts/theme-manifest.md`.
- **Runtime.** Add `components/effects/SoulSea.qml`, which wraps the
  `ShaderEffect`. Its properties are `pointer`, `hover`, `glow[7]`,
  `fail`, `open`, `paused` and the tints, and it owns the easing and the
  ripple ring buffer, with the projection maths ported from the
  prototype. Add `modules/wallpapers/WallpaperScene.qml`, the per-screen
  background windows from S0, which instantiate it when the active
  manifest declares a scene. `awww` keeps drawing the still underneath,
  so a shader failure shows the still (D-028's fail-soft rule).
- **Cores follow workspaces.** `HyprState`'s active workspace on that
  monitor lights its core. Occupied workspaces hold a faint ember
  (glow 0.15). Workspaces above seven light nothing.
- **Ripples only on a bare workspace** (decided). When the monitor's
  active workspace has any window, the scene stops spawning ripples,
  lets the live ones finish, and drops the pointer shadow. The swell and
  parallax keep running in the gaps at the reduced rate S0 settled on.
  On an empty workspace, everything runs. The window count comes from
  `HyprState`.
- **Policy** stays in `AmbientController`, which is the only owner. The
  scene renders when motion is enabled, reduced motion is off, ambient
  isn't off, nothing is fullscreen, the machine isn't on battery, and
  the desktop is exposed. "Exposed" means the workspace has no windows,
  or the pointer was over the scene in the last 10 s. Otherwise it
  holds a still frame and stops its timer.
- **Pref.** "Live wallpaper" on/off in prefs, on by default only when
  the S0 budget held.

Validate:
- Headless: the scene component in a `FloatingWindow` preview, with
  frames at rest, mid-ripple and with each core lit.
- Live: on both hosts, check pointer delivery, that the scene pauses
  under a fullscreen window, the battery behaviour, and the GPU numbers
  from S0 again.
- Check that LoTM and Cyberpunk still use `awww` and look unchanged.

S2 shipped as D-094 with three changes from this plan: the scene sits
on the bottom layer (awww shares the background layer, and the later
surface wins), there is no `cores` key (the shader always draws seven),
and the shader gained shadow strings (filaments and one thread per
core). Live cost on shitbox: about 4 % of the render engine.

### S3 — The Sunless lock variant

- **Decision.** Add a `sunless` lock variant, which extends D-037 and
  D-091. It amends D-028 narrowly: a lock variant may instantiate a
  runtime-owned effect component that the lock host provides; it still
  never ships shader code.
- **Host.** `ThemeLock.qml` / `ThemeLockPreview.qml` expose the runtime's
  `SoulSea` to the variant. Choose between a property holding the
  component and an import path the host puts on the QML import list. A
  host-provided component keeps the theme from depending on runtime
  file layout.
- **Nix.**
  - Add `"sunless"` to `lockscreenVariants`.
  - Generalize `lotm-lockscreen-theme` into a per-variant store copy.
  - Add a `sunless)` case to `rice-lock-screen`, exporting
    `RICE_LOCK_THEME_PATH`, `RICE_LOCK_REDUCE_MOTION` and the scene tints.
  - Support `--preview` and `--dry-run` for the new variant.
- **Main.qml** follows the layout and state table above:
  - Unlock timing goes through the shared `ThemeLock` mechanism
    (450 ms, 0 under reduced motion).
  - Caps Lock comes from the `keyboard.capsLock` shim.
  - The idle pause after 30 s matches LoTM's.
  - One screen only (decided): the scene, clock and field render on
    `ThemeLock`'s primary screen, and every other output keeps the plain
    black lock surface. The variant doesn't change this.
  - Runes use the SVG sources through `Shape`/`Image` until S4 lands.
- **Fail-open.** If the shader fails, the lock shows the S1 still and
  stays fully usable. Never block on the effect.

Validate:
- Run `rice-lock-screen --preview` with `RICE_LOCK_PREVIEW_ACCEPT=sunless`
  and capture frames for rest, typing, refusal, Caps Lock and unlock.
- Run `--dry-run`.
- Lock for real on both hosts: password, wrong password, suspend and
  resume while locked, a monitor hot-plug, and a kill test to confirm
  the session lock releases (fail-open).

### S4 — Sunless Runes font

- Commit the twenty glyphs as stroke SVGs under
  `themes/shadow-slave/assets/runes/rune_01.svg`… These are the source
  of truth (the table above).
- Package `pkgs/sunless-runes`. Inkscape `object-stroke-to-path` turns
  the strokes into outlines, then a fontforge script imports each
  outline at U+E000 + i, sets em 1000 and side bearings, and emits
  `SunlessRunes.otf`, family "Sunless Runes". Add a check derivation
  that asserts all twenty code points exist (`fc-query`).
- Add the font to the theme's `fonts.packages`. The lock renders
  `String.fromCharCode(0xE000 + i)` with a random `i`, never repeating
  the previous one, and the stroke-in animation becomes an opacity and
  blur reveal per glyph.

Validate:
- The font check passes.
- Lock preview frames with 1, 12 and 40 runes, so the field scrolls to
  keep the newest rune visible.
- Reduced motion shows runes with no animation.

S4 shipped as D-099 (the original runes built into a font from SVG at
rebuild), then the user chose Elder Futhark and D-100 replaced it: the
lock writes the 24 letters in Noto Sans Runic, which is already
installed, so there is nothing to build.

### S5 — Popout threads: the Spell's weave behind the bar popouts

This is the user's idea. Every bar popout (control centre, power, tray
hatch, calendar) sits on a particles.js-style field: drifting motes
joined by fine threads where they pass close. An opaque veil covers the
field, so only a faint movement shows through. Close motes are joined by
threads, and threads reach toward the pointer in the accent. The prototype has a working version with a veil
switch at 78, 86 and 94 %; the user chose **78 %** on 2026-12-03.

- **Decision and contract.** Add a backdrop to the popout frame
  settings LoTM already uses (`widgets.bar.settings.frame.popout`):
  `backdrop = { kind = "threads"; tint = "fg.primary"; reach = "accent.primary"; veil = 0.78; count = 36; }`.
  Tints are token refs; `count` and `veil` are clamped to the
  motion-contract budgets. `kind` comes from a closed list
  (`[ "threads" ]`). Popouts without a backdrop are unchanged.
- **Runtime.** `components/effects/ThreadField.qml` is a `Canvas` (or
  `Shape` if Canvas costs too much). Its parameters, from the
  prototype:
  - about 36 motes of 1–1.6 px drifting at 4–12 px/s and wrapping at
    the edges;
  - mote-to-mote threads under 110 px at 0.9 px, alpha `(1 − d/110)·0.9`
    (strong enough to read through the 78 % veil);
  - pointer links under 130 px in the reach colour;
  - 30 fps.

  `BarPopout.qml` mounts it under a `bg.elevated` rectangle at the veil
  opacity and above the plate frame. `running` is true only while the
  popout is open and visible.
- **Motion rules.** Reduced motion shows one still frame. The field
  fades in with the popout's own open transition and is never animated
  separately.
- **Theme.** Sunless sets the backdrop. LoTM and Cyberpunk stay
  unchanged, though either could opt in later through data alone.

Validate:
- Headless popout frames with the field at rest and with the pointer
  inside.
- Profile CPU with the control centre open for 60 s on shitbox.
- Contrast of the popout text over the chosen 78 % veil meets AA, with
  the pointer threads at full strength behind it. If it fails, raise
  the veil, not the text colour.

S5 shipped as D-101 with three changes from this plan. The backdrop
is `widgets.bar.settings.popoutBackdrop`, not part of `frame.popout`
(a nine-slice image, rail style only). It runs at 20 fps with batched
strokes, because the first version cost 13 % of a core. And the veil is
90 %: at 78 % `fg.muted` fell to 3.2:1 over a full-strength thread, so
the veil was raised as this plan said.

### S6 — Identity (epic Phase B)

- Make the wallpaper stills original SVGs, rasterized by the build:
  Soul Sea, Forgotten Shore, Dark City, Crimson Spire.
- Add workspace icons in `assets/icons/` as low-opacity core glyphs in
  `widgets.workspaces.settings`.
- Commit a `preview.png` once the scene ships.
- Apply any name changes from the user's check of the novel.
- **Images:** none are required, because every still above is geometric
  SVG. Optional extras the user could source: one or two dark seascape
  or stone photographs as alternative wallpapers in the picker, and a
  grain or paper texture if the SVG stills look too clean. Each one
  must carry a redistributable licence (see Direction).

S6 (D-104, 2026-12-08): three stills were drafted; the user kept only
the Crimson Spire, redrawn after their reference (a tiered red tower on
a rock island in a storm). It is generated by
`assets/wallpapers/src/stills.py`; the Soul Sea scene keeps to its own
still, so the Spire is visible; the first login after a boot draws the
Soul Sea; `preview.png` is a capture of the live shell. The user kept
the plain cores as workspace icons (rune-in-ring and runes-alone were
mocked up and declined) and kept the seven region names. S6 is done.

### S7 — The Spell speaks (epic Phase C)

- **Rune glance labels** (`[ESSENCE]`, `[SOUL]`, `[THREADS]`) go through
  the existing label settings in `widgets.<id>.settings`, as LoTM's
  diegetic labels do. The seven-step rank scale goes on the meters and
  OSD, if their settings can express it; if not, that's a contract
  proposal, not a runtime edit.
- **Notifications in the Spell's voice** use the messenger persona
  mechanism from #86. Screenshots read
  `[You have received a Memory: Captured Vision.]` with the real file
  under it.
- **Terminal:**
  - Prompt via `_prompt-lib.nix`.
  - Spell greeting lines.
  - A fastfetch "rune sheet" via `_fastfetch-lib.nix`
    (`[Rank]`, `[Aspect: NixOS]`, `[Shadow Cores: n/7]`).
  - Neovim, btop, bat, yazi and cava from the existing generators.

S7 shipped as D-105 (2026-12-08). Changes from the plan: the bar glance
and the OSD had no label settings, so the contract gained
`system.settings.labels` and `osd.settings.levels`; personas gained a
plain `card` variant; the greeting gained `lines`. The "[Shadow Cores:
n/7]" fastfetch row was not done (a dynamic value fastfetch cards can't
compute); the sheet labels the real rows instead.

### S8 — Chrome and motion (epic Phase D)

- **Window borders and motion** come from `tokens.chrome` and
  `tokens.motion.compositor` through the Hyprland adapter. Check the
  focus fade with `borderFade` on.
- **Cursor** via `_cursor-theme.nix`: an ash arrow with a white-flame
  hotspot.
- **Boot:** see "S8b — Entering the Spell" below.

### S8b — Entering the Spell: boot menu, splash and login

Planned 2026-12-08 with the user. One sequence from power-on to the
desktop: the boot menu, the passphrase on the black sun, then the Spell
greeting you at login. The lessons from LoTM's boot shape it:
Plymouth draws in software on every output, so a full-screen moving
image lagged badly (D-086), and after living with the climb the user
dropped it (D-087). So the splash moves only small sprites, and the one
big moment plays on the GPU after login, short and once per login.

The user's reference images 9 ("Aspirant! Welcome to the Nightmare
Spell.", a ring of runes in a web of threads) and 10 (threads meeting
at one bright point) are inspiration only. Nothing from them ships;
everything is drawn by shaders and the rune font.

1. **Boot menu (Limine, D-092).** `integration.boot.menu` with the Soul
   Sea as the dimmed wallpaper and branding "The Nightmare Spell". The
   menu takes a JPEG/PNG path and the Soul Sea is an SVG rendered at
   build, so either let `menu.wallpaper` take an `.svg` that the build
   rasterizes (a small D-092 amendment) or commit a PNG render. Prefer
   the amendment: one source.
2. **Passphrase splash (Plymouth, D-044).**
   - `sigil`: a new `assets/boot/black_sun.svg`, the black sun with its
     thin ash corona, recoloured to the white flame like any sigil.
   - The ink ring stays (it frames every theme's sigil), drawn full
     (D-077).
   - `promptLabel = "[Speak your True Name.]"`, the lock's words.
   - **Runes for bullets.** Each typed character shows a random Elder
     Futhark rune instead of a dot, never the same twice in a row, as on
     the lock. Contract: `integration.boot.bullets = { family; glyphs; }`
     (a font family the build finds through fontconfig over the
     system's font packages, since `_theme.nix` can't name a package,
     and a string of glyphs). The build
     renders one PNG per glyph in the accent; the script picks with
     `Math.Random`. Themes without it keep the dot. Small sprites only,
     so it stays smooth in software.
   - Shutdown and reboot show no splash (D-086).
3. **Entering the Spell (login, D-053).** The session awakening gains a
   `kind`: `"fog"` (today's, the default) or `"threads"`. Sunless sets
   `threads` with `title = "[Aspirant! Welcome to the Nightmare Spell.]"`.
   - 0–0.8 s: on black, fine threads drift in from the edges and pull
     toward one bright point at the black sun's place.
   - 0.8–1.6 s: the point flares in the white flame, and the 24 runes
     write themselves around it in a ring while the threads tie into
     it. The title fades in under the ring in the Spell's voice
     (display font, italic).
   - 1.6–2.6 s: the ring and threads part outward and thin, and the
     live Soul Sea and desktop show through.
   - About 2.6 s in all (within D-053's hold and lift bounds), once per
     login, on every screen, never taking input or focus, as D-053.
     Reduced motion: the title fades in and out over the veil, no
     threads.
   - Runtime: a `ThreadsAwakening` effect in `components/effects/`,
     sharing `ThreadField` from S5 (so this lands after S5), the ring as
     text in the rune font. Theme-blind: tints are token refs, glyphs a
     setting, the title copy theme data.
   - Optional later: a Spell chime under it from S9's cue set, muted by
     default (D-024).

Order: S5 first (ThreadField), then the splash (1, 2), then the login
moment (3). Each lands with its own D-number.

Step 3 shipped as D-103 (2026-12-08): about 3.6 s, centred on the
black sun's place; reduced motion plays nothing, as every awakening
(not the title-only fade suggested above).

Steps 1 and 2 shipped as D-102 (2026-12-08). Changes from the plan:
`bullets` takes a font file, not a family, because the build has no
system fonts; the sigil gained curved shadow strings and a faint orbit;
and the menu SVG amendment went in as planned.

Validate:
- `rice-boot` builds the Sunless splash; a render of the bullet runes
  and sigil; `plymouthd --debug` with `plymouth --show-splash` and
  `ask-for-password` in a VM or on a spare TTY to watch the runes.
- A real boot on shitbox (LUKS): passphrase, a wrong passphrase, then
  the login moment.
- Headless frames of the login moment at each step, with and without
  reduced motion; GPU cost during it on shitbox.

S8 shipped as D-106 (2026-12-08): data through the existing chrome and
compositor tokens, plus the `sunless-flame` cursor from
`assets/cursor/src/cursors.py`. The focus fade is on for Sunless (no
`borderFade`); boot was done in S8b.

### S9 — Sound and apps (epic Phases E, F)

- **Sound:** a sparse cue set (a Spell chime, a shadow step), muted by
  default (D-024).
- **Apps:** VS Code, Spotify, Discord and Zen themes generated from the
  manifest through the existing generators (#84, #85).

S9 shipped as D-107 (2026-12-08): five cues from sox recipes, muted by
default, the chime also under the login greeting; VS Code, Spotify,
Discord and Zen from the existing generators. With S9 the plan is done.

## Risks

| Risk | Mitigation |
|---|---|
| A full-screen shader drains the battery or costs GPU all day | S0 budget gate; pause when covered, fullscreen or on battery; half resolution at 30 fps; a pref to turn it off |
| The background layer doesn't get pointer events where expected | S0 confirms this first; fallback is parallax driven only by the scene's own hover, or no pointer reaction |
| `ShaderEffect` can't pass arrays | vec4 packing (S0) |
| The lock breaks if the effect fails | Fail-soft still image; lock logic never waits on the scene; kill test in S3 |
| Theme logic leaks into the runtime | The scene is a generic `kind` with token-ref tints; review against "no per-theme conditionals" |
| Art reads as derivative or AI-made | Geometric, typographic stills only; the user reviews each one |
| Popout particles distract or cost CPU | Opaque veil (78 %, theme-set); 30 fps cap; runs only while open; still frame under reduced motion |
| Lore details are wrong | Names marked as placeholders; verified in S5 |

## Out of scope

- Animated wallpapers for LoTM or Cyberpunk. They could adopt a scene
  kind later, but nothing here changes them.
- Mapping typed characters to runes.
- Global cursor tracking by polling `hyprctl cursorpos`.
