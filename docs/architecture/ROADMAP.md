# Rice Framework — Roadmap

Vertical-slice ordering (D-014): build a minimal LOTM desktop first, extract the
framework from working code. Only generalize what already exists in the slice —
never speculate abstractions. The legacy bar (`modules/programs/quickshell/ui/`)
keeps running until the new shell reaches parity (Phase 8).

A task is done only when it runs, is wired into the shell (if UI), and leaves no
fallback hacks behind. Status: ⬜ pending · 🔄 in progress · ✅ done.

## Phase 0 — Branch ✅

Branch `feature/rice-framework-v0` off `rice/lotm-foundation`.

## Phase 1 — Greenfield runtime skeleton 🔄

Goal: Hyprland → Quickshell → something stable on screen. Structure, not features.

- Runtime tree at `modules/rice/runtime/quickshell/` (final location per D-007):
  `shell.qml` + `core/` (static-value `Theme`, `ShellState` with IPC toggles) +
  empty surfaces (`bar/TopBar`, `launcher/`, `dashboard/`, `osd/`,
  `notifications/`) + MOCK services (`NetworkState`, `AudioState`,
  `BluetoothState`, `WallpaperState`, `NotificationState`) following the
  service-contract shape.
- `scripts/rice-lint.sh` (import allowlist + theme-literal ban) in
  `nix flake check` from day one (D-015).
- Exit: shell launches next to old bar; IPC visibly toggles empty regions;
  `Theme.*` readable everywhere.

## Phase 2 — Launcher MVP (vertical-slice anchor) ⬜

- Opens/closes via Super+Space (one hyprland.nix keybind → `qs ipc`), Esc,
  click-outside; static dummy app grid; styled via `Theme.*` only; simple inline
  open/close transition (deliberately local — Motion extracts it in Phase 3).
- Exit: key → opens → closes smoothly; zero hardcoded style values.

## Phase 3 — Motion v1 ✅

- ✅ `core/Motion.qml` — semantic specs (`panelOpen`, `panelClose`, `stateChange`)
  resolved from Theme motion tokens (D-010); collapse to 0ms when motion is off.
- ✅ `core/MotionAnim.qml` — the one animation primitive (fade/scale/slide are the
  property it's attached to, not separate types).
- ✅ All surfaces migrated: launcher (fade+scale), dashboard (fade+scale),
  notification center (slide+fade), OSD (fade + animated value bar).
- ✅ Debug overlay (`modules/debug/`) — theme source, surface flags, service
  states, overlay FPS; toggled via `shell toggleDebug`. Paid for itself on day
  one (diagnosed the focused-monitor bug).
- ✅ Early partial-real `services/hypr/HyprState.qml` (native Hyprland binding,
  D-008 tier 1): `focusedScreenName` drives launcher focused-monitor-only
  visibility. Note: compare monitors by NAME — `HyprlandMonitor.screen` is
  unreliable on Quickshell 0.2.1.
- Exit criterion verified: zero inline animation parameters outside `core/`.

## Phase 4 — Theme system v1 (LOTM only, structured) ✅

- ✅ `modules/rice/themes/lotm/_theme.nix` — real manifest source: LOTM palette
  (umber/parchment/antique-gold/fog/crimson), typography, metrics, motion,
  icon overrides. Ends the D-014 static-Theme waiver.
- ✅ `core/ManifestLoader.qml` — sole manifest reader; theme-neutral defaults
  deep-merged under the file; watches the file → live re-theme on edit.
  Path: `$RICE_MANIFEST` env (dev) → `~/.config/rice/manifest.json`.
- ✅ `core/Theme.qml` rewired to manifest tokens; adds `icon()` resolution.
- ✅ Semantic icon system (D-016): `components/Icon.qml` renders glyph or theme
  image file; launcher + OSD migrated to icon names; LOTM ships hand-drawn
  sigil SVGs (settings seal, watcher's eye) in `assets/icons/`.
- ✅ Minimal Nix wiring: `modules/rice/nix/manifest.nix` HM module serializes
  the active theme to `rice/manifest.json` (validation/index remain Phase 7).
- Exit verified: recoloring the desktop is a one-file edit in the theme dir,
  live-reloaded; no style or icon literals in surfaces.

## Phase 5 — Services v1 (real OS integration) ⬜

Replace one mock at a time, porting from the legacy implementations in
`modules/programs/quickshell/ui/services/` where they exist — preferring native
Quickshell APIs / DBus over their current CLI polling (D-008). Order:

1. ✅ WallpaperState — watches the shared persist file
   (`~/.config/wallpaper/current`), `setWallpaper` runs the same awww command
   as wallpaper-restore. Note: the command path has no UI caller yet — first
   exercised by the wallpaper picker surface.
2. ✅ AudioState — `Quickshell.Services.Pipewire` (`Pipewire.defaultAudioSink`
   with `PwObjectTracker`); verified live against wpctl. No polling.
3. ✅ NetworkState — event-driven nmcli (D-008 tier 3, justified: no native NM
   module, no QML DBus): long-lived `nmcli monitor` stream + 400ms debounce,
   zero polling; escape-aware field parser; connect/disconnect/rescan commands.
   Caveats: connect/disconnect have no UI caller yet (first exercised by the
   network popout); no auto-recovery if NetworkManager restarts (available
   flips false; shell restart recovers).
4. ✅ BluetoothState — native `Quickshell.Bluetooth` (tier 1): live
   BluetoothDevice objects (paired/connected filter), adapter power command,
   connect/disconnect by address. bluetoothctl eliminated.

Services expose a `mock: bool` flag; the debug overlay tags each row
MOCK / live / n-a from it.

Phase 5 complete (2026-07-03): all system services real except
NotificationState (Phase 6 by design). Command paths without UI callers are
listed above and get exercised as their surfaces land.

## Phase 6 — Notification Center ✅

- ✅ `NotificationState` real on Quickshell's `NotificationServer` (D-008
  tier 1): tracked notifications in the mock's wrapper shape (UI unchanged),
  `dismiss`/`clearAll`, `received(entry)` signal. Gotcha recorded: tracked-model
  insertion is async — arrival consumers get the entry ON the signal, they must
  not look it up.
- ✅ Toasts surface: top-right stack, auto-expire (5s), click-to-dismiss,
  Motion fade, capped depth. Center gains clear-all.
- ✅ swaync handoff path defined: one notification daemon at a time. Phase 7
  disables swaync on rice hosts once the shell autostarts, while non-rice hosts
  keep swaync. Phase 16 closes the remaining notification parity backlog:
  actions, inline reply, urgency styling, and DND.

## Phase 7 — Nix integration layer ✅

- ✅ `mkThemeManifest` (`modules/rice/nix/_manifest-lib.nix`): validates the
  closed-core token schema, meta, icon files, raster sources at eval — a broken
  theme fails `nixos-rebuild`/CI with a precise message, never the running shell.
- ✅ Raster pipeline (D-011): theme-declared `assets.rasterize` renders SVGs to
  PNG at build (resvg); manifest exposes `assets.raster.<name>`. LOTM pathway
  SVGs → 22×64px PNGs. (Correction, D-017: `pathways_png/` turned out to be
  authored color art, not derived rasters — it stays; the pipeline serves true
  silhouette cases.)
- ✅ Runtime installed as named Quickshell config `rice`
  (`~/.config/quickshell/rice`); `rice-shell` launcher (prod/dev modes, kills
  only rice instances); autostart via Hyprland exec-once under `rice.enable`.
- ✅ Keybinds: Super+Space launcher, Super+N center, Super+Sec+Ter+N clear-all —
  all via `quickshell -c rice ipc`; swaync binds retained on non-rice hosts.
- ✅ swaync handoff: `services-swaync` disabled when `rice.enable` — the shell
  owns org.freedesktop.Notifications from next rebuild.
- Old `theme.json` generation retires with the legacy bar (Phase 8), which
  still consumes it.
- Still one theme; switching remains the config value (machinery is Phase 10).

## Phase 8a — Generalization: widget system ✅

- ✅ Widget contract implemented: `widgets/WidgetDescriptor.qml` (widgetId,
  contractVersion, region, priority, monitorPolicy, services, settings,
  glance/popout) + `widgets/Registry.qml` — surfaces render only from the
  registry; manifest `widgets.<id>` overrides placement/settings (L-001).
- ✅ Service injection real (D-009): TopBar resolves declared service ids to
  singletons; widgets never import services.
- ✅ Three widgets, theme-neutral names: `WorkspacesGlance` (identity 100% from
  theme settings, numeric fallback when unconfigured), `ClockGlance`
  (Quickshell SystemClock, no timers), `SystemClusterGlance` (network/audio/
  battery glance).
- ✅ The LOTM pathway catalog is now pure theme data
  (`widgets.workspaces.settings.items` — authored `pathways_png/` emblem icons
  per D-017, plus colors + labels).
- ✅ `Theme.assetUrl` resolver (`raster:<set>/<file>`, absolute, root-relative)
  and `Theme.widgetConfig(id)`. PowerState real via native UPower (note:
  `UPower.ready` does not exist on 0.2.1 — guard with device properties).
- TopBar stays hidden by default until 8b retires the legacy bar.

## Phase 8b — Generalization: parity + retirement 🔄

- ✅ Single-open popout system (L-002): `ShellState.activePopout` +
  `modules/bar/BarPopout.qml` — anchored below the bar aligned to the widget's
  region, click-outside + Esc close, service injection like mounts, IPC
  `shell togglePopout <id>` for scripting/testing.
- ✅ System cluster popout: volume slider + mute (live Pipewire), wifi list
  with connect/disconnect/rescan, bluetooth power + device connect.
- ✅ Power widget (glance + menu popout): Lock/Logout/Reboot/Shutdown via new
  `SessionState` service — legacy power menu parity.
- ✅ Inline wifi password prompt: NetworkState maps nmcli's secrets error to
  semantic `passwordNeededFor`; the row expands a masked input (Enter joins).
  Other errors collapse to one line; popout clears stale state on open.
- ✅ Tray inside the system popout (L-009, never bar icons): native
  `Quickshell.Services.SystemTray` via `TrayState`; click = activate. Phase 28
  closes context menus through app-native menu display.
- ✅ D-012 bridge: themes ship `palette.legacy` (derived from their tokens in
  `_theme.nix`); `modules/rice/nix/_legacy-palettes.nix` merges them into the
  classic palette registry; `rice-bridge` points `environment.desktop.theme.scheme`
  at the active rice theme. Accent trick: mauve/blue/sapphire map to the
  theme's accents, so default style options recolor with zero changes.
  GTK/Qt/hyprlock/Hyprland go LOTM at the next rebuild.
- ✅ Retirement: TopBar visible by default; `modules/programs/quickshell/`
  (legacy bar + old theme.json), `reload-bar`, `kill-bar-dev` deleted;
  exec-once runs only `rice-shell`; `kbar` alias repoints to rice-shell.
- Hard-won fact: `toString ./path` in flake eval DROPS string context — a
  manifest carrying such a path is not GC-protected. `mkThemeManifest` now
  interpolates (`"''${themeDir + "/assets"}"`), which also narrows the
  reference to just the assets dir.

Phase 8 complete (2026-07-06): the framework exists — descriptor registry,
injected services, themed popouts, tray, Nix bridge, single runtime tree.

## Phase 9 — Second theme (validation) ✅

One theme only (cyberpunk chosen over pokemon), data-first. Purpose: prove the
contract; fix what it breaks.

- ✅ `modules/rice/themes/cyberpunk/_theme.nix` — deliberately data-ONLY
  manifest: neon token set, Orbitron/Chakra Petch typography, hard radii,
  snappier motion durations, glyph-only icon overrides, glyph workspace
  identities, `palette.legacy` bridge entry. Zero asset files, zero plugins.
- ✅ Contract gap found and fixed (the phase's purpose): `WorkspacesGlance`
  rendered identity icons only as images, so a data-only theme couldn't
  express workspace identity. The widget now applies the D-016 heuristic to
  `settings.items[].icon` — "/" means assetUrl image, anything else is a font
  glyph tinted with the item's color. Additive, widget-owned schema; no
  contract text change needed (widget-contract leaves settings widget-defined).
- ✅ Nix wiring: `cyberpunk` in the `rice.theme` enum; legacy palette entry in
  `_legacy-palettes.nix`. The stale pre-contract pokemon scaffold (README-only,
  described a structure the contract replaced) retired along with its dead
  enum entry and asset-dir options.
- Verified: both manifests build via `mkThemeManifest`; `rice-lint` clean;
  shitbox system evals with either theme active (D-012 scheme follows);
  12s live shell smoke test per theme (`RICE_MANIFEST` dev path) — zero QML
  errors on both, confirming the glyph arm and the unchanged image arm.
- Still open (by design): no wallpapers/preview.png yet — those become
  meaningful with the Phase 10 switcher.

## Phase 10 — Rice switcher ✅

- Two-layer switch machinery (D-003), concretized as D-018:
- ✅ `mkThemeIndex` (`modules/rice/nix/_index-lib.nix`): builds every theme
  under `themes/`, installs `~/.config/rice/themes.json` (displayName,
  manifest, preview, wallpapers per theme — all store paths). Previews:
  authored `assets/preview.png` wins; otherwise a token-swatch card is
  derived at build with ImageMagick (D-011). `meta.preview` removed from the
  contract before any theme used it.
- ✅ `rice-switch` (`modules/rice/nix/switch.nix`): validates against the
  index, atomic pointer write to `$XDG_STATE_HOME/rice/active`, wallpaper
  orchestration (first theme wallpaper via the shared awww flow — dormant
  until themes ship wallpapers), IPC nudge `rice reload` for the
  pointer-file-creation case.
- ✅ Live re-bind: `ManifestLoader` resolves `$RICE_MANIFEST` → pointer via
  index → default `manifest.json`, watching all three files; IPC
  `rice active` exposes the resolved theme for scripting/tests.
- ✅ Switcher UI: `modules/switcher/ThemeSwitcher.qml` — preview cards from
  `Theme.catalog`, active ringed, click switches via new `RiceState` service
  (runs rice-switch; pointer/index knowledge stays in core). Super+T /
  `shell toggleSwitcher`; mutually exclusive with launcher/dashboard.
- Verified: index + previews build; home generation builds; rice-lint clean;
  sandboxed-HOME live test — shell resolves pointer at startup, `rice-switch`
  re-binds the running shell via the file watch alone (<2s), bogus names
  rejected; switcher screenshot confirms themed cards + active ring.
- Requires a rebuild to land on the host (themes.json, rice-switch, keybind).

## Phase 11 — Per-theme wallpapers + wallpaper switcher ✅

Each rice owns its wallpaper set; browsing/cycling stays inside the active
theme's set. Concretized as D-019.

- ✅ Build-time glob: `mkThemeManifest` enumerates `assets/wallpapers/`
  (png/jpg/jpeg/webp, natural-sorted) into `assets.wallpapers` as store paths
  sharing the assets-dir store copy; missing dir → `[]`; themes never
  hand-list (contract's "required ≥1" amended). Index inherits it. Seeded:
  lotm (golden_fog, misty_mountains), cyberpunk (rain_night).
- ✅ `services/prefs/PrefsState.qml` — sole writer of
  `$XDG_STATE_HOME/rice/prefs.json` (`{ schemaVersion, wallpapers.<theme> }`),
  theme-blind (theme name passed in by callers), FileView setText +
  atomicWrites. Concretizes ARCHITECTURE state category 3.
- ✅ `modules/wallpapers/` — `WallpaperCommands` (module-layer singleton, the
  single apply path: setWallpaper + recordWallpaper together; first real UI
  caller of the Phase 5 command path), `WallpaperIpc` (`wallpapers next`),
  `WallpaperPicker` surface (active theme's grid, current ringed, next
  button, empty-state text; fourth mutually-exclusive center-stage surface).
- ✅ rice-switch restores the theme's remembered wallpaper (stale store path
  re-matched by basename) else `wallpapers[0]`, else keeps current; reads
  prefs, never writes.
- ✅ Keybinds: Super+W → picker on rice hosts (fzf wallpaper-picker moves to
  the non-rice branch), Super+Alt+W → cycle.
- Bug found by the sandbox test and fixed: `WallpaperState`'s persist-file
  watch never fired when the file was created by our own first write (watch
  on a missing file, same gotcha as D-018's pointer) — now reloads explicitly
  after a successful apply.
- Verified: index/manifest builds (incl. synthetic empty-wallpapers theme),
  rice-lint, home generation; sandboxed live loop — cycle wraps within the
  theme, prefs.json created and updated only on user apply, switch cyberpunk
  → lotm restored the remembered (non-first) wallpaper; screenshot confirms
  the themed grid with current-wallpaper ring. Requires a rebuild to land.

## Phase 12 — Live lockscreen theming ✅

Concretized as D-020: the lockscreen joins the rice at lock time.

- ✅ hyprlock.conf declares `$rice_*` hyprlang variables (12 colors + 2
  fonts) with rebuild defaults from the D-012 bridge; the spec lives once in
  `modules/programs/_hyprlock-vars.nix`, shared with the lock-screen script.
- ✅ `lock-screen` resolves pointer → index → active manifest (read-only) and
  rewrites the variable lines: legacy palette → `rgba(hex+alpha)`, display/
  mono fonts (LOTM locks in Cinzel, cyberpunk in Orbitron). `--print-config`
  dry-run flag for testing.
- ✅ New optional `assets/lockscreen/` role (globbed like D-019 wallpapers via
  the generalized `globImages`): lock background precedence = theme lockscreen
  asset → live wallpaper → baked. LOTM ships a 4K Klein/Backlund still
  (derived from authored video — hyprlock cannot render video) and the four
  extracted frames joined its wallpaper set.
- ✅ Latent bug fixed: the script's monitor/wallpaper seds matched
  `key = value` but HM emits `key=value` — both had been silent no-ops
  (lockscreen never followed the live wallpaper). Now whitespace-tolerant
  EREs.
- Verified: home generation builds; generated conf has vars before sections
  and only expected diffs; sandboxed dry-runs — lotm → gold/Cinzel/Klein
  lockscreen, cyberpunk → cyan/Orbitron/live wallpaper, bogus pointer →
  index default, missing index → defaults byte-stable, monitor sed fires and
  leaves the background's empty `monitor=` alone. Real-lock check after
  rebuild: `rice-switch cyberpunk` + lock → cyan/Orbitron without rebuild.
- Later integration (D-037): LOTM's official lockscreen is now the LOTM
  Quickshell variant selected by `assets.lockscreenVariant = "lotm"`; the
  rice-native/hyprlock-themed path remains available as `--variant default` and
  is still used by Cyberpunk.

## Phase 13 — Motion v2 + ambient foundation ✅

Concretized as D-021 (ambient effects engine) and D-022 (motion v2). First
phase of the LoTM immersion plan: capability systems before content — the
runtime gains atmosphere machinery; LOTM opts in as pure data.

- ✅ Manifest easings honored: `Theme` resolves named curve strings
  (warn-and-default OutCubic); they had been contract-declared but ignored.
  Optional `durations.ceremonial` (defaults to slow). Validation for both in
  `mkThemeManifest` — plus `tokens.effects` shape/type checks and the L-005
  token-ref-only tint rule (negative-tested: literal color and unknown layer
  type both fail the build with precise messages).
- ✅ Ambient engine: `core/Effects` (sole effects-config reader; structural
  budgets ≤4 layers/≤12 particles/opacity caps), theme-neutral T1 primitives
  `components/effects/{FogLayer,ParticleField,VignetteLayer}` (Canvas painted
  once, transform/opacity animation only), per-monitor
  `modules/ambient/AmbientLayer` (layer-shell Bottom, empty input mask,
  unmapped + Loader-unloaded when paused).
- ✅ Governor: `modules/ambient/AmbientController` — the one place run/pause
  policy lives — pushes `ShellState.{ambientActive,reduceMotion}` from
  PrefsState (new `motion` prefs block: reduce, ambient auto|off) +
  PowerState (battery ⇒ pause) + HyprState (new `anyFullscreen` via Wayland
  foreign-toplevel watchers, event-driven). IPC `ambient status|setMode|
setReduceMotion` for scripting/tests. `Motion.enabled` folds in
  reduce-motion; new `awaken` spec drives the bar's one-shot startup reveal.
- ✅ LOTM manifest: easings + ceremonial=700 + ambient=true + three layers
  (fog in fog-blue, gold ember motes, sunken vignette). Cyberpunk untouched —
  manifest evals byte-equivalent (no effects key; loader defaults fill in).
- Verified: rice-lint clean; both manifests build; sandboxed live run — zero
  QML warnings, `ambient status` truthful, reduce-motion and mode=off each
  pause and restore live, three `rice-ambient` windows on the bottom layer
  unmap to 0 on pause and remap on resume (hyprctl layers). Budget: ambient
  OFF = 0.0% CPU over 10s (contract steady-state holds); ambient ON = 8.1%
  of one core across 3 monitors (T1 continuous drift; acceptable for the
  opt-in tier — the Phase 20 shader path is the planned cheaper fog).
- Caveats: the fullscreen gate's live flip was not exercised (watchers attach
  and count correctly over real toplevels; flip is a property binding) — first
  fullscreen video will confirm. Fog drifts in from offscreen over ~1 min by
  design (roll-in beats pop-in; also hides governor restarts). Bug found by
  the smoke test: unqualified `requestPaint()` inside `Connections` is a
  ReferenceError — qualify with the Canvas id.

## Phase 14 — Launcher v2: the Summoning ✅

Concretized as D-023: surface-level settings reuse the existing widget config
namespace. The first daily-use center-stage surface is now real.

- ✅ `services/apps/AppsState.qml` wraps Quickshell `DesktopEntries` (native
  tier 1): exposes visible desktop apps, stable sorted rows, and the single
  `launch(app)` command path. Launcher UI no longer binds to `DesktopEntries`
  internals.
- ✅ First `utils/` resident: `Fuzzy.qml`, a pure side-effect-free matcher used
  by `AppsState.search(query, limit)`. Ranking covers app name, generic name,
  comment, id, startup class, categories, and keywords.
- ✅ `modules/launcher/Launcher.qml` replaced the dummy grid with search input,
  ranked card grid, mouse hover selection, keyboard navigation (arrows), Enter
  launch, Esc/click-outside close, and desktop icon rendering through
  `Quickshell.iconPath` with a semantic fallback.
- ✅ Motion wiring: `Motion.surfaceReveal`/`surfaceConceal` aliases preserve the
  Phase 13 behavior under the named Phase 14 vocabulary; `Motion.sealPress`
  drives the activation pulse and collapses under reduce-motion.
- ✅ LOTM configures the Summoning through `widgets.launcher.settings`
  (placeholder, epigraphs, result layout). Cyberpunk ships no launcher settings
  and therefore keeps the neutral launcher copy and behavior.
- Verified: editor diagnostics clean; `rice-lint` clean; `nix flake check`
  clean; LOTM manifest + theme index build; live dev shell with LOTM manifest
  loads with zero launcher QML/icon warnings; path-specific IPC opens/closes the
  launcher and responds (`ambient status`). Automated typed-launch smoke was
  attempted with a harmless temporary desktop entry, but the marker did not fire
  under the available Wayland automation; manual type/launch remains the final
  host check after rebuild.

## Phase 15 — Observatory + Vitals ✅

Dashboard stops being a placeholder: it is now the Observatory, a descriptor-
driven surface for real system vitals and flavor panels.

- ✅ `services/system/SystemStatsState.qml` — real Linux vitals service: CPU
  deltas from `/proc/stat`, memory from `/proc/meminfo`, root disk usage, and
  first valid hwmon temperature. This is the deliberate D-008 tier 4 exception:
  one short 3s poll because aggregate load/memory/disk/temperature have no
  native event source in Quickshell.
- ✅ `widgets/meters/SystemMetersDashboard.qml` — built-in dashboard widget with
  four vial-style meters and real numbers always visible: CPU %, memory %,
  temperature °C or `n/a`, and disk %. Danger thresholds tint only the affected
  meter border/fill (the corruption-edge styling); no dashboard-wide alarm.
- ✅ `widgets/epigraph/EpigraphDashboard.qml` — generic flavor-text widget fed
  entirely by settings. Themes with no settings get neutral Observatory copy.
- ✅ Dashboard compositor migrated to the registry: `Dashboard.qml` renders
  `Registry.byRegion("dashboard")`, injects `systemStats`, closes on Esc or
  click-outside, and only appears on the focused monitor. Widget contract text
  now names `dashboard` as a surface-defined region.
- ✅ Keybind: on rice hosts Super+D now toggles the dashboard; non-rice hosts keep
  the old wofi binding. LOTM configures Observatory epigraphs and Beyonder meter
  labels/colors through `widgets.epigraph.settings` and `widgets.meters.settings`;
  Cyberpunk gets the plain widgets with no theme changes.
- Verified: editor diagnostics clean; `rice-lint` clean; LOTM manifest + theme
  index build; live dev shell with LOTM manifest loads, opens/closes the
  dashboard through path-specific IPC, and reports no Phase 15 QML/runtime
  warnings. Initial `nix flake check --print-build-logs` was blocked by the
  pre-existing `statix` warning in `modules/programs/vscode.nix`; that blocker
  was fixed immediately after Phase 15 and the full flake check passed.

## Phase 16 — Sound v1 + Gramophone + Correspondence ✅

Concretized as D-024: sound is event-bound and default-muted, media is native
MPRIS, and the notification parity backlog is closed in the Quickshell runtime.

- ✅ `core/Sound.qml` — semantic sound facade, gated by `ShellState.soundMuted`,
  playing theme assets through the Nix-owned `rice-sound-play` wrapper. Durable
  pref lives in `PrefsState.sound.muted` (default true) and is bridged by
  `modules/sound/SoundController`; IPC `sound status|setMuted|toggleMuted|test`.
- ✅ LOTM `assets/sounds/` — two small original WAV cues (`sealed-letter.wav`,
  `red-seal.wav`) mapped as `assets.sounds.notification` and
  `notification-critical`. Cyberpunk remains unchanged and therefore silent.
- ✅ `services/mpris/MprisState.qml` — Quickshell native MPRIS wrapper selecting
  the playing client when present; exposes track metadata/progress and
  play/pause/previous/next/seek commands.
- ✅ `widgets/media/` — Gramophone built-in (bar glance + popout) registered via
  the descriptor registry and injected with `mpris`. LOTM configures labels via
  `widgets.media.settings`; default themes get neutral copy.
- ✅ Correspondence upgrade: `NotificationState` now exposes actions, inline
  reply metadata, image/app metadata, urgency, and invoke/reply commands. The
  center renders letter-styled cards with urgency strips, action buttons,
  inline reply fields, dismiss/clear, and a durable DND toggle
  (`PrefsState.notifications.dnd`). Toasts respect DND and only play sound after
  a visible toast is appended.
- Verified: editor diagnostics clean for changed QML; `rice-lint` clean;
  LOTM manifest + theme index build; `nix flake check --print-build-logs`
  clean; live dev shell with LOTM manifest loads, opens/closes the Phase 16
  surfaces through IPC, and reports no Phase 16 runtime warnings beyond the
  known notification-owner/portal warnings in an already-running desktop.

## Phase 17 — The Artifact Satchel ✅

Concretized as D-025: clipboard history becomes a first-class center-stage
surface, with sealed entries persisted through PrefsState extras.

- ✅ `PrefsState.extra(namespace, key, fallback)` and `setExtra(namespace, key,
value)` add the generic namespaced extras bucket without changing the
  prefs.json sole-writer rule. First namespace: `satchel.sealed`.
- ✅ `services/clipboard/ClipboardState.qml` wraps `cliphist` with event-triggered
  commands: list on surface open, decode/copy on activation, delete on request.
  The long-lived watcher remains Hyprland's existing
  `wl-paste --watch cliphist store` process.
- ✅ `modules/satchel/Satchel.qml` — Super+V surface with search, keyboard
  selection, Enter to copy, `P` to seal/unseal, Delete/Backspace to forget, and
  artifact-card styling. It follows the same focused-monitor, Esc, click-outside,
  and mutual-exclusion pattern as launcher/switcher/wallpapers.
- ✅ Nix wiring: `cliphist` and `wl-clip-persist` are installed for Hyprland
  hosts; rice hosts bind Super+V to `shell toggleSatchel`. LOTM configures the
  Artifact Satchel title, placeholder, empty state, and sealed label through
  `widgets.satchel.settings`; Cyberpunk gets neutral defaults.
- Verified: editor diagnostics clean for changed QML/Nix; `rice-lint` clean;
  LOTM manifest + theme index build; `nix flake check --print-build-logs`
  clean; seeded `cliphist` with a harmless entry and live-smoked Satchel through
  IPC using the built LOTM manifest. Because `cliphist` was not in the current
  user PATH before rebuild, the smoke prepended the Nix store `cliphist` bin;
  the Home Manager package addition makes that permanent after rebuild.

## Phase 18 — Ritual & Divination Dressing ✅

Concretized as D-026: delegate slots are runtime-owned visual variants, not theme
behavior overrides, and divination panels are ordinary dashboard widgets fed by
injected services.

- ✅ Power-menu delegate slot: `PowerMenuPopout` keeps the default linear list for
  unconfigured themes and adds a known `radial` delegate selected by
  `widgets.power.settings.delegate`. Both delegates call the same injected
  `SessionState` actions, so the LOTM ritual circle is visual dressing only.
- ✅ `Motion.ritualAssemble` adds the ceremonial motion name used by the radial
  power delegate and collapses under the existing reduce-motion governor.
- ✅ `services/weather/WeatherState.qml` owns weather and sky state: hourly/on-
  demand wttr.in current conditions when curl/network are available, graceful
  fallback errors when absent, and local moon phase via `utils/Moon.qml`.
- ✅ `widgets/divination/WeatherDashboard.qml` and `CalendarDashboard.qml` extend
  the Observatory through the descriptor registry with injected `weather` data.
  The calendar panel shows real date data plus local lunar phase/illumination.
- ✅ LOTM manifest configures the ritual labels, weather/calendar panel copy, an
  authored `assets/preview.png`, and completed semantic sigil icon overrides for
  power, calendar, moon, and weather roles. Cyberpunk remains unconfigured and
  therefore keeps default widgets/delegates.
- Verified: editor diagnostics clean for changed QML; `rice-lint` clean; LOTM
  manifest + theme index build; `nix flake check --print-build-logs` clean;
  live dev shell with the built LOTM manifest loads, opens/closes dashboard and
  power popout through path-scoped IPC, and reports no Phase 18 runtime warnings
  beyond the expected duplicate notification-owner/portal warnings in an
  already-running desktop.

## Phase 19 — Tarot Draw Plugin ✅

Concretized as D-027: theme plugins are validated source directories with entry
QML files, loaded fail-soft by the registry, and limited to injected services.

- ✅ Manifest plugin packaging: `mkThemeManifest` validates `plugins[].source`
  directories and `entry` files, serializes source directories as store paths,
  and keeps plugin-local assets available at runtime.
- ✅ Registry plugin loading: `Registry.byRegion()` now merges built-ins with
  ready plugin components from `Theme.plugins`; broken plugin components warn
  and skip without taking down the shell.
- ✅ `themes/lotm/widgets/TarotDraw/` proves the contract with a dashboard plugin
  that receives `prefs`, `theme`, and `motion` from the dashboard mount and
  persists one daily draw in `extras.tarotDraw.daily`.
- ✅ LOTM ships seven authored tarot face SVGs plus a derived-style card back,
  `Motion.cardFlip`, and `widgets.tarotDraw.settings` copy. Cyberpunk remains
  plugin-free and unchanged.
- Verified: editor diagnostics clean for changed QML/Nix/docs; `rice-lint`
  clean; LOTM manifest + theme index build; `nix flake check --print-build-logs`
  clean; live dev shell with the built LOTM manifest loads, opens/closes the
  dashboard through path-scoped IPC, instantiates `tarotDraw`, and reports no
  plugin-load errors or duplicate runtime singleton warnings beyond the expected
  duplicate notification-owner/portal warnings in an already-running desktop.

## Phase 20 — Shaders: fog + ink reveal ✅

Concretized as D-028: the shader tier is runtime-owned, precompiled by Nix, and
always backed by the existing T1/T0 visuals.

- ✅ Runtime shader packaging: the installed `quickshell/rice` config is now a
  small derivation that copies the runtime tree, runs `qsb --qt6` over
  `components/effects/shaders/*.frag`, and writes a generated shader manifest
  beside the compiled `.qsb` files. Dev path runs still work without generated
  shaders.
- ✅ `components/effects/ShaderSurface.qml` is the fail-soft T2 loader. It reads
  the generated shader manifest and creates a `ShaderEffect` only for compiled
  runtime-owned shaders, so missing dev assets silently leave callers on their
  T1/T0 fallback path.
- ✅ Fog now prefers the compiled `fog.qsb` layer when present and falls back to
  the existing Canvas blob drift when absent. It remains governed by
  `ShellState.ambientActive`, so reduce-motion/battery/fullscreen pauses still
  unload the ambient layer.
- ✅ `InkReveal.qml` adds a brief shader garnish for `Motion.surfaceReveal` on the
  launcher, dashboard, and satchel panels. Their normal fade/scale transitions
  remain the authoritative T0 behavior.
- Verified: editor diagnostics clean for changed QML/Nix/docs; `nixpkgs-fmt`
  clean for `modules/rice/nix/shell.nix`; `rice-lint` clean; production runtime
  build emits `fog.qsb`, `ink-reveal.qsb`, and a generated shader manifest with
  both shader names; active LOTM manifest + theme index build; `nix flake check
--print-build-logs` clean; live dev-path smoke with an empty shader manifest
  falls back without shader warnings; live production store-path smoke opens the
  launcher, dashboard, and satchel against compiled shaders without
  `ShaderEffect` errors.

## Phase 21 — Idle: the fog rises ✅

Concretized as D-029: idle warning is a transient hypridle hint handled by the
ambient governor, not a new lock owner.

- ✅ Hypridle integration is additive and rice-gated. A pre-timeout listener sends
  `ambient setIdleHint on` before the primary idle timeout and clears it on
  resume, leaving existing DPMS, suspend, lock, before-sleep, and after-sleep
  behavior intact.
- ✅ `AmbientController` now tracks the raw idle hint and publishes
  `ShellState.idleApproaching` only through the same governor gates used for
  atmosphere except the battery pause: motion/ambient enabled, reduce-motion
  off, ambient mode not off, and not fullscreen. `ambient status` reports both
  the raw hint and the gated effective state.
- ✅ `IdleOverlay.qml` mounts one input-transparent `rice-idle` overlay per
  monitor, so ordinary input still reaches the compositor and cancels hypridle.
- ✅ `IdleVeil.qml` provides the visual warning: a compiled `idle-veil.qsb` wash
  when the production shader path is available, with a T1 fallback of fog plus
  vignette when shaders are absent.
- Verified: editor diagnostics clean for changed QML/Nix/docs; `nixpkgs-fmt`
  clean for `modules/services/hypridle.nix`; `rice-lint` clean; production
  runtime build emits `idle-veil.qsb` and a generated shader manifest containing
  `fog`, `idle-veil`, and `ink-reveal`; active LOTM manifest + theme index build;
  hypridle eval shows the rice-enabled host gets the 3540s idle-warning listener
  while the non-rice host keeps only its existing DPMS/suspend listeners; `nix
flake check --print-build-logs` clean; live dev-path smoke toggles
  `idleHint/idleApproaching` on and off through IPC with shader fallback; live
  production store-path smoke toggles the same state against the compiled shader
  runtime without `ShaderEffect` errors.

## Phase 22 — World events & hidden lore ✅

Concretized as D-030: hidden lore is runtime-owned flavor-event plumbing fed by
theme settings, with every hook defaulting off.

- ✅ Launcher incantations: `widgets.launcher.settings.incantations` maps exact
  normalized phrases to generic flavor events. LOTM enables two phrases; themes
  without entries keep ordinary launcher behavior.
- ✅ Hour bell and daily fog surge: `modules/lore/LoreController.qml` owns timed
  hooks from `widgets.worldEvents.settings`, plays optional semantic sounds, and
  emits the same transient event edges as manual hooks. `lore status` and
  `lore trigger ...` provide path-scoped smoke controls.
- ✅ `LoreOverlay.qml` renders short input-transparent flavor messages and fog
  surges, then unmaps itself. With all hooks disabled it has no active timers or
  visible surface.
- ✅ Calendar secret: `widgets.calendar.settings.secret` turns a dashboard
  calendar click into the same flavor-event path. LOTM uses the Klein-calendar
  copy; unconfigured themes do nothing on click.
- Verified: editor diagnostics clean for changed QML/Nix/docs; LOTM manifest,
  production runtime, and theme index build; LOTM manifest reports all four
  hidden-lore hooks enabled while Cyberpunk leaves them unconfigured; dev-path
  and production store-path smoke tests show `lore status` and `lore trigger`
  for `hourBell`, `calendarSecret`, and `dailyFogSurge` increment the transient
  flavor/surge counters without QML warnings; `rice-lint` and `nix flake check
--print-build-logs` clean.

## Phase 23 — Volume/brightness OSDs ✅

Concretized as D-031: OSDs render explicit user-initiated control edges while
services remain the source of displayed system values.

- ✅ `BrightnessState` adds a small real service around `brightnessctl`, exposing
  `value`, `percent`, `available`, `busy`, `error`, plus `refresh`, `setValue`,
  and `step` commands.
- ✅ `OsdController` owns the path-scoped `osd` IPC target for `volumeUp`,
  `volumeDown`, `toggleMute`, `brightnessUp`, `brightnessDown`, `showVolume`,
  `showBrightness`, and `status`. Per-monitor OSD windows stay
  presentation-only.
- ✅ `Osd.qml` now renders either volume or brightness with themed icon, value
  bar, unavailable state, and a short auto-hide edge from `ShellState.osdSerial`.
- ✅ Rice-enabled Hyprland media keys route through OSD IPC with direct `wpctl` /
  `brightnessctl` fallbacks when the shell is not running; non-rice hosts keep
  their previous direct bindings.
- Verified: editor diagnostics clean for changed QML/Nix/docs; `nixpkgs-fmt`
  clean for `modules/services/hyprland.nix`; `rice-lint` clean; production
  runtime and LOTM manifest build; rice-enabled host eval routes XF86 volume and
  brightness keys through `osd` IPC with direct fallbacks, while the non-rice host
  keeps direct `wpctl`/`brightnessctl` bindings; production store-path smoke shows
  `osd status`, `osd showVolume`, and `osd showBrightness` increment
  `osdSerial` and switch `osdKind` without QML warnings.

## Phase 24 — Optional dock retired

Concretized as D-032, then retired on 2026-07-10: the dock experiment is removed
from the active shell.

- ✅ `AppsState` now exposes `findApp(match)` and `rowForApp(app)` helpers so
  surfaces can resolve app specs without binding to `DesktopEntries` internals.
- ✅ The bottom app dock was removed from `shell.qml`; LOTM no longer enables
  `widgets.dock.settings`. App launch now stays with the launcher.
- Verified: editor diagnostics clean for changed QML/Nix/docs; `nixpkgs-fmt`
  clean for `modules/rice/themes/lotm/_theme.nix`; `rice-lint` clean; LOTM
  manifest, production runtime, and theme index build; original production smoke
  mapped the dock without QML warnings before the surface was retired.

## Phase 25 — LOTM plugin widget pack ✅

Concretized as D-033: theme-specific LOTM dashboard widgets stay self-contained
inside the plugin contract.

- ✅ `widgets/RitualLedger/RitualLedger.qml` adds a compact daily ritual checklist
  that persists namespaced daily state through injected `prefs` only.
- ✅ `widgets/PathwayCompass/PathwayCompass.qml` adds a compact pathway compass
  that is driven entirely by manifest settings and requires no services.
- ✅ LOTM registers both plugins through the manifest plugin list and configures
  their copy/data under `widgets.ritualLedger.settings` and
  `widgets.pathwayCompass.settings`.
- Verified: editor diagnostics clean for changed QML/Nix/docs; `nixpkgs-fmt`
  clean for `modules/rice/themes/lotm/_theme.nix`; `rice-lint` clean; LOTM
  manifest, production runtime, and theme index build; built LOTM manifest
  contains both plugin descriptors and settings; production store-path smoke maps
  the dashboard layer and opens it without plugin load errors, QML exceptions, or
  zero-size font warnings; `nix flake check --print-build-logs` clean.

## Phase 26 — Theme specialisations ✅

Concretized as D-034: generated NixOS/Home Manager specialisations provide the
explicit full-chrome theme switch path while preserving fast pointer switching.

- ✅ Rice theme names derive from packaged theme directories, keeping generated
  specialisations aligned with available theme packages.
- ✅ `rice.specialisations.*` adds configurable generation of `rice-<theme>`
  NixOS specialisations. Each generated config forces `rice.theme` and
  `environment.desktop.theme.scheme` to the target theme and disables recursive
  specialisation generation.
- ✅ Generated system specialisations remain available through their explicit
  `/run/current-system/specialisation/rice-<theme>/bin/switch-to-configuration`
  workflow. D-040 removes specialisation activation from the per-user
  `rice-switch` transaction.
- Verified: editor diagnostics clean for changed Nix/docs; `nixpkgs-fmt` clean;
  `nix eval` shows `rice-cyberpunk`, `rice-lotm`, and the existing
  `with-nvidia`; generated cyberpunk config forces both rice and desktop schemes;
  Home Manager activation package and shitbox toplevel builds contain switchers
  for both rice theme specialisations. D-040 later isolates those system
  switchers from `rice-switch`.

## Phase 27 — External theme packages ✅

Concretized as D-035: rice themes can now be supplied as package roots outside
the bundled `modules/rice/themes` tree.

- ✅ `rice.themes.<name>.package` accepts an external theme package root containing
  `_theme.nix`; bundled themes remain auto-discovered.
- ✅ Manifest and theme-index builders consume one shared theme package map, so
  active manifests, `themes.json`, and generated Phase 26 specialisations can see
  bundled plus external packages.
- ✅ Plugin manifests now serialize the theme package root and a
  theme-root-relative QML entry, making bundled and external plugins load through
  the same runtime path.
- ✅ The legacy palette bridge can resolve `palette.legacy` from configured rice
  theme packages, allowing external themes to drive rebuild-time Hyprland and HM
  colors as long as they expose the existing legacy palette shape.
- Verified: editor diagnostics clean for changed Nix/docs; `nixpkgs-fmt` clean;
  active LOTM manifest, theme index, production runtime, Home Manager activation,
  and shitbox toplevel build; built LOTM manifest contains theme-root-relative
  plugin entries; runtime smoke opens the dashboard without plugin load errors;
  inline external-package probe confirms `rice.themes.<name>.package` participates
  in the package map and theme index builder.

## Phase 28 — Tray context menus ✅

Concretized as D-036: tray menus stay app-native and are opened from the system
popout rather than reimplemented by the shell.

- ✅ `TrayState` now exposes `itemById`, `secondaryActivate`, and `displayMenu`
  alongside existing activation.
- ✅ System popout tray icons keep left-click activation, open native menus on
  right-click or long-press, use middle-click for secondary activation, and honor
  `onlyMenu` tray items by opening the menu on left click.
- ✅ Menu-capable tray icons get a subtle hover border in the popout without
  adding tray chrome to the bar.
- Verified: editor diagnostics clean for changed QML/docs; `rice-lint` clean;
  production runtime and active LOTM manifest build; runtime smoke opens the
  system popout without QML errors; `git diff --check`; `nix flake check --print-build-logs`.

## Phase 29 — Terminal adapter + daily tarot greeting ✅

Concretized as D-042 (issues #71, #73): terminal tools read the active rice
through one read-only adapter, and the daily tarot draw shows up in fish.

- ✅ `_active-manifest-lib.nix` extracts the index → pointer → store-manifest
  resolver; `rice-hyprland-theme` now uses it (unchanged behaviour, existing
  switch check passes).
- ✅ `rice-query` (`active`, `manifest`, `get`, `pref`, `--json`) with
  0/1/2 exit semantics; ~15 ms per call.
- ✅ `rice-terminal greeting | command-not-found`, driven by
  `widgets.terminal.settings`; Home Manager module `rice-query` installs both
  and appends the greeting to the fastfetch `fish_greeting` (`lib.mkAfter`)
  and adds `fish_command_not_found` with fallback to fish's default handler.
- ✅ Tarot card catalog moved from `TarotDraw.qml` to
  `widgets.tarotDraw.settings.cards` (with stable ids); the plugin records
  `{ date, id, index }` and still reads the legacy `card` index.
- ✅ Auto draw: with `greeting.daily.autoDraw`, the first terminal of the day
  claims a card through `prefs claimDaily` IPC (`modules/prefs/PrefsIpc.qml` →
  `PrefsState.claimDaily`, first writer per day wins); the dashboard shows the
  same card. Without a running shell nothing is written.
- ✅ LOTM wires the greeting to the tarot record ("Today's omen · XVIII · The
  Moon — …", or "The cards are still face-down…") and "Unknown incantation:
  <cmd>". Cyberpunk is unconfigured and keeps fish defaults.
- Verified: new `rice-query` flake check (shellcheck, pointer resolution,
  get/pref, id/index/legacy/stale/missing records, corrupt prefs, unconfigured
  theme, malformed/missing/mutable index, read-only); `rice-theme-switch`,
  `rice-lint`, `rice-manifest-validation` pass; generated fish functions
  inspected and run against a sandboxed state dir; dev shell with the new LOTM
  manifest renders the tarot card from the settings catalog with the same
  warning set as the current manifest.

## Phase 30 — Window inspector (Spirit Vision) ✅

Concretized as D-043 (issue #76): hold Super+I to see every visible window's
real PID, CPU, memory, process count, and workspace.

- ✅ `services/windows/WindowStatsState.qml` — held-only probe (1s, first
  follow-up at 350ms so CPU appears quickly) over `hyprctl -j clients/monitors`
  and `/proc/*/stat`; subtree CPU/RSS; special and fullscreen visibility rules;
  shared-PID windows flagged.
- ✅ `modules/inspector/` — `InspectorController` (IPC `inspector
  open|close|toggle|status`, service hold) and per-monitor `InspectorOverlay`
  (input-transparent Overlay layer, load-coloured auras, info cards, header).
- ✅ Keybinds on rice hosts: Super+I press/release, Super+Shift+I toggle.
- ✅ LOTM dresses it as Spirit Vision ("Spirituality · CPU 4.2%",
  "Corruption · RSS 6.7 GiB", "Entangled souls · processes 15", "Realm ·
  workspace 3"). Cyberpunk is unconfigured and gets the neutral inspector.
- Verified: `rice-lint`; generated Hyprland Lua carries the press and release
  binds and passes `luac -p`; dev shell (LOTM and Cyberpunk manifests) opens via
  IPC with 4 windows across 3 monitors and plausible PID/CPU/RSS, ~5% of one
  core while open; after close `updatesActive` is false, no windows are held,
  and no `rice-inspector` layer remains; no QML warnings from the new files.

## Phase 31 — Boot splash (the Threshold) + console palette ✅

Concretized as D-044 (issues #68, #70): the LOTM build boots through the
gray fog and its TTYs speak in parchment and umber.

- ✅ `integration.boot` (sigil, promptLabel, font) validated by
  `mkThemeManifest` and kept out of the runtime manifest; Cyberpunk's
  manifest is byte-identical.
- ✅ `_plymouth-theme.nix` + `_plymouth-theme.script`: generated script
  theme with sigil, glow, drifting fog, 60-frame ink ring, themed
  passphrase/question/message callbacks.
- ✅ `rice-boot` NixOS module: Plymouth theme and font for opted-in themes,
  `console.colors` from `palette.legacy` for every rice theme; follows
  `rice.theme` and specialisations. LOTM gets the Fool sigil, "The Threshold
  asks", and Cinzel; Cyberpunk keeps `nixos-bgrt` with its own palette.
- ✅ `rice-boot` flake check: 16-colour palette contrast for every bundled
  theme, complete splash build output.
- Verified: QEMU VM (virtio-gpu, systemd initrd) boots the LOTM splash; a
  stand-in `systemd-ask-password` unit shows the themed prompt, renders one
  bullet per typed character, and unlocks with the typed passphrase; the
  console shows all 16 colours on the LOTM background; `rice-lint`,
  `nix flake check`, shitbox and stickytop builds.
- Real boot on shitbox (2026-11-19) showed three faults, now fixed: the
  logo jumped up-left when `i915` loaded in stage 2 and replaced simpledrm
  (now loaded in the initrd, and the script lays out again on resize); the
  ring never finished because `boot-duration` lived on the wiped root (now
  persisted); and the shutdown splash looked frozen (the ring now drains).
  `/etc/machine-id` is persisted too, so `journalctl -b -1` reaches the
  previous shutdown.
- Pending: a second real boot and shutdown on shitbox with these fixes.

## Phase 32 — Workspace moods (Above the Gray Fog) ✅

Concretized as D-045 (issue #77): Super+0 rises above the gray fog.

- ✅ `HyprState.activeWorkspaceNames`; theme-neutral `focus` named workspace
  on Super+0 / Super+Shift+0.
- ✅ `modules/mood/` — `MoodController` (only reader of
  `widgets.mood.settings`, IPC `mood status`, entry sound after startup
  settles) and per-monitor `MoodBackdrop` (Background layer, fade, caption
  beside the real workspace name, optional fog veil: wash + fog sea).
- ✅ Derived state only: effective DND is pref OR mood; `AmbientLayer` swaps
  in the mood's resolved layers on that screen; `Effects.resolve` keeps the
  budgets.
- ✅ LOTM: "Above the Gray Fog" — the Fool's throne greyed out by a fog-blue
  wash and a dense fog sea, pale full-screen fog, sparse motes, a light
  vignette, DND, `lore` cue. Cyberpunk has no mood.
- Verified: `rice-lint`, `nix flake check`; dev shell with the LOTM manifest:
  entering `focus` sets the mood, DND (pref untouched), the mood layers and
  the backdrop; leaving clears all and unloads the backdrop; restarting the
  shell inside re-derives the mood. Cyberpunk: `mood status` shows nothing
  configured and no `rice-mood` layer; its manifest is byte-identical.

## Phase 33 — Sky conditions (Crimson Moon + living weather) ✅

Concretized as D-046 (issue #78): the atmosphere follows the real moon and
weather.

- ✅ `modules/sky/SkyController` — `fullMoon` (local lunar calc, window),
  `rain`/`fog` (WeatherState kind, only probed when a preset needs it), IPC
  `sky setMoon|setWeather|status`.
- ✅ `tokens.effects.presets` validated by `mkThemeManifest` (new negative
  cases in `rice-manifest-validation`); `core/Effects` applies extra layers,
  retints, and strength gains within the budgets; new `rain` layer type
  (`components/effects/RainLayer`).
- ✅ `skyLines` (epigraph) and `skyLabels` (calendar) settings.
- ✅ LOTM: the Crimson Moon turns fog, embers and vignette ritual crimson and
  switches the Observatory to crimson-moon lines, with "Crimson Moon" above
  the real phase and illumination; rain adds fog-blue streaks; real fog
  thickens the fog layer. Cyberpunk declares nothing; its manifest is
  byte-identical.
- Verified: `rice-lint`, `rice-manifest-validation`, `nix flake check`; dev
  shell with compiled shaders and the LOTM manifest: auto state (first
  quarter, clear) has no conditions; forcing full moon, rain, and fog each
  activates exactly its preset (rain adds a fourth layer); the dashboard
  shows the crimson copy beside the real moon data; returning to auto
  clears everything.

## Phase 34 — Theme window motion (fog-emerge / burn-away) ✅

Concretized as D-047 (issue #79), amending D-039.

- ✅ `rice-hyprland-theme` emits Lua for `hyprctl eval` (the `keyword`
  transport had been dead since the Lua config); runs on start and on
  `config.reloaded`. Mapping: border colours (`bg.elevated` inactive, as the
  generated config shows), `animations.enabled`, compositor motion; rounding
  and gaps stay with the generated config.
- ✅ `tokens.motion.compositor` validated by `mkThemeManifest` and the
  adapter; baseline animations shared via `programs/hyprland/_animations.nix`.
- ✅ Reduce-motion turns compositor animation off, live.
- ✅ LOTM: windows pop in at 85% on OutQuint over 400 ms while fading up,
  close in a 280 ms InCubic shrink with a 160 ms fade; workspaces
  slide-fade vertically; layers fade. Cyberpunk declares nothing and keeps
  the baseline; its manifest is byte-identical.
- Verified: `rice-theme-switch` (new cases: theme motion, baseline restore
  on switching back, reduce-motion; rollback still restores),
  `rice-manifest-validation`, `rice-lint`, `nix flake check`; live on
  Hyprland 0.56: LOTM → reduce → Cyberpunk → LOTM each produced the expected
  `hyprctl animations` table and border colour, rounding unchanged, no
  config errors.

## Phase 35 — Theme cursor (quill and glove) ✅

Concretized as D-048 (issue #80), extending D-047.

- ✅ `integration.cursor.shapes`: theme SVGs plus fractional hotspots,
  validated by `mkThemeManifest`; `_cursor-theme.nix` builds hyprcursor and
  XCursor into one icon theme with the standard alias names.
- ✅ `rice-hyprland-theme` applies the cursor live after its Lua chunk and
  refuses a cursor that is not installed (checked before any effect); themes
  without one get the base style cursor back.
- ✅ The rebuild-time default follows the configured theme through the rice
  bridge (`HYPRCURSOR_THEME`, startup `setcursor`, GTK).
- ✅ LOTM `lotm-quill` at 24 px: gilded quill (default), white butler's
  glove (pointer), serifed I-beam, brass hourglass (wait; static, so nothing
  animates under reduce-motion), quill with hourglass (progress), gilded
  double arrows with a crimson lozenge (resize), compass rose (move),
  astrolabe reticle (crosshair), broken wax seal (not-allowed). Cyberpunk
  declares none; its manifest JSON is unchanged.
- Verified: `rice-theme-switch` (new case: theme cursor live, base cursor on
  switching back, uninstalled cursor fails with no effects; rollback ends
  on the previous cursor), `rice-manifest-validation` (seven negative cursor
  cases, shapes stripped from JSON), `nix flake check`; live on Hyprland
  0.56 the built theme loaded through hyprcursor at size 24.
- Limitation: XWayland and GTK3 apps pick up a switched cursor only after
  they restart, and only once the rebuild-time default matches (D-048).

## Phase 36 — Window chrome (gilt border, tarot group bar) ✅

Concretized as D-049 (issue #81), extending D-047.

- ✅ `tokens.chrome`: active-border gradient and group-bar colours, text and
  font, all token refs; validated by `mkThemeManifest` and the adapter.
- ✅ `borderSweep = "once"`: the border gradient turns once on focus change
  (two `slow` durations, `standard` curve); never loops; off under
  reduce-motion.
- ✅ Group-bar baseline (`programs/hyprland/_chrome.nix`) shared by the
  generated config and the adapter, so themes without chrome restore it.
- ✅ LOTM: the focused border is antique gilt at 45° (pale glint
  `state.warn` → gold → bronze shadow `bg.surface2` → gold) and sweeps once.
  Group tabs are tarot cards: the chosen card gilded with dark ink in
  Cinzel, the rest face-down in umber with muted text. Cyberpunk declares
  none and keeps a single-colour border and the stock group bar.
- Verified: `rice-theme-switch` (new case: chrome applied for the theme,
  baseline restored on switching back), `rice-manifest-validation` (eight
  negative chrome cases), `nix flake check`; live on Hyprland 0.56 the
  LOTM chunk applied and read back exactly (gradients, Cinzel,
  `borderangle` once).

## Phase 37 — Beyonder's notebook prompt ✅

Concretized as D-050 (issue #72), extending D-042.

- ✅ `widgets.terminal.settings.prompt`: workspace catalog/glyph/format, git
  label, failure label; built per theme into a Starship config and a fish
  snippet; fish selects the active theme's at startup via `rice-query`.
- ✅ LOTM: `☉ White Tower 3` before the path, `Sequence [!3+1?1]` with the
  real counts, and `failed ritual · 130 INT` beside the real exit code and
  signal. Cyberpunk declares no prompt and keeps the base config.
- ✅ Render time: the workspace is read on shell start and terminal focus,
  not per prompt; measured 7.7 ms per prompt (base 7.4 ms), +22 ms startup.
- Verified: new `rice-prompt` flake check (fish syntax, workspace mapping
  and fallback, rendered labels beside real values, Cyberpunk builds
  nothing), `nix flake check`; rendered in fish against the live session.

## Phase 38 — Beyonder Characteristic card + themed terminal tools ✅

Concretized as D-051 (issue #74).

- ✅ fastfetch card per theme from `widgets.terminal.settings.fastfetch`,
  picked from the active theme at greeting time; LOTM shows the gilded Fool
  sigil as an image (sixel in foot, kitty protocol in kitty; braille
  elsewhere) beside "Beyonder Characteristic": Vessel · user, Pathway
  · distro, Sequence · kernel, Awakened · uptime, Grimoire · shell,
  Spirituality · mem, Artefacts · pkgs, each beside its real value, then
  the daily omen.
- ✅ `integration.tools`: LOTM's btop meters run fog → gold → rust, bat reads
  gold keywords, verdigris strings and fog functions, yazi wears gilt tabs
  and mode badges, and cava burns umber → gold → parchment.
- ✅ Cyberpunk: tool configs, starship and bat settings evaluate to the same
  store paths as before; only the greeting function gained the card guard,
  which falls through to the unchanged base greeting.
- Verified: new `rice-tools` flake check (aligned card, labels beside keys,
  logo drawn, bat theme compiles and colours roles, btop key count),
  `rice-manifest-validation` (two negative `integration.tools` cases),
  `nix flake check`; the LOTM greeting rendered end to end with live values.

## Phase 39 — Neovim colourscheme + epigraph start screen ✅

Concretized as D-052 (issue #75).

- ✅ `widgets.terminal.settings.neovim`: a token-derived colourscheme and a
  start screen, built per theme into Lua data modules and loaded from the
  active theme at startup.
- ✅ LOTM: gold keywords, verdigris strings, fog functions, parchment
  properties, muted italic comments; rust only for errors and deletions.
  The start screen opens on "Above the Gray Fog" with the day's
  Observatory epigraph and "Recent manuscripts" beside the real paths.
- ✅ Cyberpunk and non-rice hosts: no module, so the editor keeps its
  current look; files and stdin skip the start screen.
- Verified: new `rice-neovim` flake check (scheme and start screen load,
  a file skips the start screen, an unknown theme changes nothing,
  Cyberpunk builds nothing), `nix flake check`; screenshots in foot under
  a headless cage compositor.

## Phase 40 — Session awakening on login ✅

Concretized as D-053 (issue #69).

- ✅ `widgets.awakening.settings`: a once-per-login fog-lift over every
  screen, input-transparent, gated by a per-Hyprland-instance marker so
  shell restarts and rebuilds don't replay it.
- ✅ LOTM: "Above the Gray Fog" / "The Fool awakens" surfaces in gold
  through the fog beside the real user and time, holds 2.2 s, then the
  fog rises off the desktop over 3.2 s; the `lore` seal sounds if unmuted.
- ✅ Reduce-motion and Cyberpunk: nothing plays (Cyberpunk's manifest is
  byte-identical).
- Verified: `rice-lint`, `nix flake check`; dev shell under a headless sway
  compositor — first start plays, a restart reports `seen`, IPC `trigger`
  forces it, reduce-motion reports `reduced`, Cyberpunk `unconfigured`.

## Phase 41 — Daily pathway colours from the tarot draw ✅

Concretized as D-054 (issue #90).

- ✅ `widgets.dailyAccent.settings`: the day's daily record lends its
  catalog entry's `accent` to `accent.primary` — the bar, dashboard,
  effects, Hyprland borders and group bar, the terminal greeting and the
  fastfetch card (variant per entry, sigil recoloured).
- ✅ LOTM: one pathway table feeds workspaces, the compass and the cards;
  each card maps to its Tarot Club holder's pathway, with a text-safe
  accent and its sigil. The Observatory card and the omen line name the
  pathway beside its colour. No draw today → antique gold and the Fool.
- ✅ The Star (XVII, Leonard's Darkness pathway) joins the deck as its
  eighth card.
- ✅ `rice-query daily`; the greeting claims before the card is drawn.
- ✅ Cyberpunk: no settings, manifest unchanged, adapter output unchanged.
- Verified: `rice-lint`, `nix flake check` (manifest validation, adapter,
  query, tools contrast and variant checks).

## Phase 42 — HyprFM follows the rice ✅

Concretized as D-055 (issue #91).

- ✅ HyprFM replaces PCManFM (flake input, SUPER+SHIFT+D, float rule,
  `inode/directory` default, gvfs/usbmuxd and preview tools).
- ✅ `rice-hyprfm-theme` writes `themes/rice.toml` from the active
  tokens and the day's accent; HyprFM reloads it live on activation,
  `rice-switch` and a daily-accent change. Activation points
  `config.toml` at it and leaves the rest of HyprFM's settings alone.
- ✅ Folder icons follow too: a generated `rice` icon theme recolours
  Adwaita's folders in the accent (the tarot card's on a drawn day).
- Verified: `nix flake check` (`rice-hyprfm`: mapping, terminal palette,
  daily accent, partial palette, bad tokens, unset-up hosts;
  `rice-theme-switch`: a HyprFM failure never blocks a switch).

## Phase 43 — Messenger notification personas ✅

Concretized as D-056 (issue #86).

- ✅ `correspondence.settings.personas` maps apps to a toast persona:
  a `letter` card variant (a sealed envelope opens before the message
  shows), a seal icon, a sound cue and a label beside the real app name. Urgency, DND, mute and reduce-motion still apply.
- ✅ LoTM: messaging apps arrive "borne by Reinette Tinekerr" with
  `sigil_messenger.svg` and `sounds/messenger.wav`.
- Verified: `rice-lint`, `nix flake check` (`rice-manifest-validation`
  rejects malformed personas); headless smoke test with
  `notify-send -a discord` (letter card) beside `-a firefox` (plain).

## Phase 44 — Shell sound cues ✅

Concretized as D-057 (issue #82).

- ✅ Cues for launcher, power, lock/unlock, workspace (rate-limited),
  satchel seal and tarot flip; plugins get a `sound` facade.
- ✅ Per-cue opt-out in prefs (`sound setCue <cue> off`).
- ✅ LoTM renders seven original cues from sox recipes in
  `assets/sounds/src/`, levelled to the existing set.
- Verified: `rice-lint`, `nix flake check`; headless shell with a
  logging `rice-sound-play`: every `sound test <cue>` plays on LoTM and
  nothing on Cyberpunk; launcher plays on open only; a manual lock
  plays, an idle lock does not; `setCue unlock off` silences unlock.

## Phase 45 — Ambient sound bed ✅

Concretized as D-058 (issue #83).

- ✅ Theme-declared bed layers with volume, sky condition and workspace
  mood; validated in the manifest.
- ✅ One managed `rice-soundscape-play` process under the ambient
  governor; pauses for MPRIS media, fades in and out, and stops itself
  if the shell dies.
- ✅ Opt-in pref (`ambient setSoundscape on`) on top of unmute;
  `ambient status` reports the bed.
- ✅ LoTM: gramophone crackle and distant bells, Backlund rain when it
  rains, and the gray fog's own wind above the fog (focus workspace).
- Verified: `rice-lint`, `nix flake check`. Headless shell with a
  logging player: opt-in starts the bed; rain adds the rain layer;
  mute, reduce-motion, ambient mode off, lock, opt-out and MPRIS
  playback (mpv) each stop it and undoing them restarts it; a
  rain/clear flicker inside the settle window changes nothing; the
  pref persists. The real player was checked against PipeWire with
  silent files: one stream, a fade before stopping, nothing left
  running, and it stops itself when its parent dies.

## Phase 46 — VS Code, Spotify and Discord themes ✅

Concretized as D-059 (issue #85).

- ✅ VS Code colour theme extension generated from tokens, sharing bat's
  syntax roles; replaces the scheme map's theme when opted in.
- ✅ Spotify via Spicetify with a generated colour scheme.
- ✅ Discord via Vesktop with a generated Vencord CSS theme (colour
  variables only).
- Verified: `rice-lint`, `nix flake check` (`rice-tools` checks the
  extension's JSON, the full Spicetify key set and the CSS shape); bat's
  theme is byte-identical after the role table moved; the home
  configuration builds, with the colours in Spotify's `colors.css`, the
  theme in VS Code's settings and `enabledThemes` merged for Vencord;
  evaluated with Cyberpunk, all three stay stock. Not yet seen running:
  the apps themselves.

## Phase 47 — Zen chrome and the Backlund Daily ✅

Concretized as D-060 (issue #84).

- ✅ Zen wrapped with autoconfig; a token-derived chrome sheet registered
  as a user sheet (colour variables only).
- ✅ New-tab page and homepage generated per theme; the shell writes the
  live feed (weather, moon, today's omen).
- ✅ LoTM: The Backlund Daily, with the dashboard's epigraphs and the
  tarot omen; Cyberpunk keeps stock Zen.
- Verified: `rice-lint`, `nix flake check` (`rice-tools` checks the sheet's
  shape, the page and that Cyberpunk gets neither). Headless Zen (sway,
  fresh profile): autoconfig runs, the sheet and new-tab URL apply, the
  chrome and floating URL bar wear the theme, and the page renders the
  feed. Headless shell: the feed is written from real weather, and
  claiming today's card turns the pending line into the omen. Ctrl+T
  couldn't be delivered headlessly; the page loads as Zen's new-tab page
  on startup.

## Phase 48 — Launcher v3: memory and a focus card ✅

Concretized as D-061.

- ✅ `utils/Frecency.qml` and launch history in PrefsState extras;
  `AppsState.search` takes usage boosts; used apps lead an empty query.
- ✅ Focus card for the top result, list for the rest, linear keyboard
  selection; LoTM drops its `columns` setting.
- Verified: `rice-lint`; headless shell (sway) with the LoTM and
  Cyberpunk manifests: seeded history orders the empty query (Zen, Foot,
  Code, Vesktop, then alphabetical), a query ranks matches, Cyberpunk
  keeps the neutral copy; a probe desktop entry launched with Enter ran
  and was recorded in `launcher.history`. Headless typing needs one
  `wtype` call for text and keys: each new virtual keyboard drops its
  first key.

## Phase 49 — Polkit prompt: A Seal of Authority ✅

Concretized as D-062.

- ✅ `services/polkit/PolkitState` (Quickshell `PolkitAgent`) and
  `modules/polkit/PolkitPrompt`: real message, identity, action id and
  PAM prompt under `widgets.polkit.settings` copy; retry feedback, shake,
  Esc cancels.
- ✅ Manifest validation for `widgets.polkit.settings` (closed keys,
  strings, `sound` names a theme sound) with must-fail cases.
- ✅ `polkit-gnome` stays defined but no longer autostarts on rice hosts.
- Verified: `rice-lint`, manifest validation, shitbox build; headless
  shell in the live session (polkit-gnome stopped for the run): a real
  `CheckAuthorization` showed the prompt, a wrong password reached PAM
  and showed the retry line, Escape cancelled and polkitd denied.
- Pending: first use on the real desktop after a re-login.

## Later surfaces (slot in after Phase 6, order by appetite)

The ambient effects tier landed as Phase 13 (D-021).

## Deferred / future

No deferred items currently tracked.

## Phase 50 — The Brass Rail, phase 1: rail frame and end caps ✅

Concretized as D-063. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ `widgets.bar.settings`: `style` (`floating` | `rail`), nine-sliced
  `frame.body` / `frame.plaque`, `caps.start` / `caps.end` and `glow`,
  with closed-key validation and must-fail cases.
- ✅ `modules/bar/RailCap` (notch turn on `Motion.instrumentSettle`,
  hover glow) and `modules/bar/RailPlaque`; a `power` cap replaces the
  power glance.
- ✅ The floating inset moved inside the bar window, so a theme can
  change the style live.
- ✅ `widgets.clock.settings.layout` (`stacked` | `inline`).
- ✅ LoTM: rail, plaque, cog and seal SVGs in `assets/bar/`; height 44.
- Verified: `rice-lint`, manifest validation, shitbox build; headless sway at rest, with the
  launcher open (cog turned) and with the power popout open from the
  seal; Cyberpunk keeps its floating bar and stacked clock.

## Phase 51 — The Brass Rail, phase 2: instruments and tray hatch ✅

Concretized as D-064. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ `Theme.hasIcon`; signal-strength icon steps; `components/GaugeIcon`
  for the vial; low and critical battery thresholds (`Motion.alarm`).
- ✅ Media `hideIdle` and `disc` (`Motion.revolution`, governor-gated);
  monitor `showLabel`; zero-width glances take no bar slot.
- ✅ Opt-in `tray` hatch widget; `components/TrayGrid` shared with the
  system popout (`showTray`).
- ✅ Closed-key validation for system, media, monitor-profile and tray
  settings, with must-fail cases.
- ✅ LoTM instrument family in `assets/instruments/`.
- Verified: `rice-lint`, manifest validation, shitbox build; headless
  sway: instruments, a 92% charging vial, the hatch with three toned
  icons and +1 and its popout, the phonograph with an mpv track playing
  and gone when idle; Cyberpunk unchanged.

## Phase 52 — The Brass Rail, phase 3: sigil bezels and needle ✅

Concretized as D-065. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ `HyprState.workspaceWindows`, `urgentWorkspaces`, `moveFocusedWindow`.
- ✅ Bezel mode in `WorkspaceItem` / `WorkspaceStrip`: empty, occupied,
  active and urgent states, plus the needle sweep.
- ✅ Middle click moves the focused window, in every theme.
- ✅ `widgets.workspaces.settings.bezel` validation with must-fail cases;
  LoTM bezel, polished bezel and needle SVGs.
- Verified: `rice-lint`, manifest validation, shitbox build; headless
  sway with faked window and urgent state (scratch copy only) showed all
  four states and the needle; Cyberpunk's strip is pixel-identical.
  Not yet seen on Hyprland: live counts, urgent clearing, the sweep.

## Phase 53 — The Brass Rail, phase 4a: capture spike ✅

Concretized as D-066. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ Windows on inactive workspaces can be captured with `ScreencopyView`
  (`live: false`).
- ✅ A hidden window's frame is the last one it drew while visible, so the
  compositor already holds the cache. Phase 4c drops the shell-side cache.
- ✅ Gotchas recorded: `refreshToplevels()` on open, global coordinates,
  and full-resolution buffers.
- Verified on the live Hyprland session with a throwaway Quickshell
  config (not in the repo). Nothing in the runtime changed.

## Phase 54 — The Brass Rail, phase 4b: the carousel drum ✅

Concretized as D-067. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ `modules/workspaceCarousel`: a controller, a surface per screen and
  the card.
- ✅ Opens on a switch, on hover and on scroll, or deliberately over IPC.
  Click, Enter or ←/→ to choose or turn, and Esc to close.
- ✅ The drum turns on `instrumentSettle` and cross-fades under reduced
  motion or the governor.
- ✅ Cards show the sigil, app icons or an ink fog, and a nameplate.
- ✅ `widgets.workspaces.settings.carousel` validation with six must-fail
  cases; LoTM card and nameplate SVGs.
- Verified:
  - `rice-lint`, manifest validation and the shitbox build pass.
  - Headless sway with faked window state (scratch copy only) showed the
    drum, the turn and the anchoring.
  - The controller's open, follow, dismiss and choose paths passed over
    test-only IPC.
  - Cyberpunk is pixel-identical, and its carousel stays off.
- Not yet seen on Hyprland: hover hit-testing on the strip, real
  scrolling, Esc and clicks (headless sway gave no pointer), and real
  app icons.

## Phase 55 — The Brass Rail, phase 4c: captures on the cards ✅

Concretized as D-068. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ Each visible card shows its workspace in miniature, from one-frame
  window captures placed by Hyprland's geometry and tinted by the theme.
- ✅ The fallback chain is capture, then app icons, then the sigil alone.
- ✅ `HyprState.refreshWindows()` and `workspaceLayout(id)`.
- ✅ `carousel.capture` validation with four must-fail cases; LoTM tints
  in the brass gold.
- Verified: `rice-lint`, manifest validation and the shitbox build pass.
  A carousel-only harness on the live Hyprland session showed real
  captures of windows on inactive workspaces.

## Phase 56 — The Brass Rail: the carousel goes full screen ✅

Concretized as D-069. Part of #92 (`docs/design/bar-brass-rail.md`).

- ✅ Full-screen overlay on the focused screen; the front card is about
  half the screen wide.
- ✅ Opened only with Super+Tab. The drop-down's switch, hover and scroll
  triggers are removed.
- ✅ Keys: ←/→, Tab, digits, Enter and Esc.
- ✅ `HyprState.refreshWindows()` waits for Quickshell's first workspace
  load.
- Verified live with a carousel-only harness; `rice-lint`, manifest
  validation and the shitbox build pass.

## Phase 57 — The Brass Rail, phase 5: hinged plates and reduce-motion ✅

Concretized as D-070. Completes #92 (`docs/design/bar-brass-rail.md`).

- ✅ Rail-style popouts hang flush from the rail and swing down from a
  hinge (`hingeSwing` with a 2° overshoot, then `hingeSettle`).
- ✅ `widgets.bar.settings.frame.popout` with two must-fail cases; LoTM
  hinged plate SVG.
- ✅ `Motion.fade`, `Motion.calm()` and `components/FadeIn`: the cog,
  needle, carousel and plates fade instead of jumping under
  reduce-motion.
- Verified headless (swing, flush placement, stretched-fade check);
  Cyberpunk's popout is unchanged; `rice-lint`, manifest validation and
  the shitbox build pass.

## Phase 58 — The Brass Rail: breathing room ✅

Concretized as D-071. Follow-up to #92 after live use.

- ✅ `widgets.bar.settings.inset` and `plaquePad`, with three must-fail
  cases.
- ✅ LoTM: a 56 px rail, inset 5, plaque padding 12, and a rail slice
  that keeps the rule's size.
- Verified headless (LoTM render; Cyberpunk's bar unchanged);
  `rice-lint`, manifest validation and the shitbox build pass.

## Phase 59 — Square gilt windows ✅

Concretized as D-072. First of three steps toward Victorian window chrome:
square frames, then shell-drawn corner ornaments, then brass-framed shell
surfaces.

- ✅ `tokens.chrome` gains `border.inactive`, `border.width`, `rounding` and
  `shadow`, and the adapter restores the baseline shape before applying
  them.
- ✅ LoTM: square corners, a 3 px gilt border, dark iron when unfocused,
  and an umber shadow.
- Verified: the switch test, manifest validation, the shitbox build, and a
  live apply with a screenshot.

## Phase 60 — Solid gilt on focus ✅

Concretized as D-073, at the user's request: no colour animation on window
borders.

- ✅ `tokens.motion.compositor.borderFade = "off"` disables the `border`
  fade; the adapter restores the baseline leaf for other themes.
- ✅ LoTM: a single solid gilt stop on focus, no sweep.
- Verified: the switch test, manifest validation, the shitbox build, and a
  live apply.

## Phase 61 — Window ornaments ✅

Concretized as D-074. Second of three steps toward Victorian window
chrome; brass-framed shell surfaces come next.

- ✅ `widgets.ornaments.settings` and `modules/windowOrnaments`: corner
  art over every window frame, re-read after compositor events, faded
  while windows settle.
- ✅ LoTM: a gilt corner bracket, dimmed on unfocused windows.
- Open: drag-moves trail by up to a second; a Hyprland plugin is the only
  way to track them frame by frame.
- Verified: the checks, the shitbox build, and a live run.

## Phase 62 — Ornaments from a Hyprland plugin (spike)

D-075. The plugin exists and passed a nested-Hyprland test; it is not
loaded by any config yet.

- ✅ `pkgs/rice-ornaments` and the `rice-ornaments-plugin` check.
- ✅ Nested test: draws, tracks motion per frame, follows focus, unloads.
- Next, after a day on the live session: load at login, set options from
  the theme at runtime only when loaded, render PNGs at build, and stand
  the shell overlay down while the plugin runs.

## Phase 63 — Brass-framed shell surfaces ✅

Concretized as D-076. Third of three steps toward Victorian window chrome.

- ✅ `widgets.plates.settings` and `components/PlateFrame`.
- ✅ LoTM: panel plates on the launcher, dashboard and notification
  centre; riveted toast plates.
- Follow-up: the dashboard logs `setMeasuredHeight is not a function` on
  close (present before this phase).
- Verified: headless shots with and without the plates, checks and build.

## Phase 64 — The boot ring is drawn full ✅

Concretized as D-077; phase 1 of `docs/design/threshold-gate-vigil.md`.

- ✅ One full ring image; no progress, seep or drain in the script.
- Verified: the `rice-boot` check and the shitbox build. Seen for real on
  the next boot.

## Phase 65 — The frame stays gold ✅

Concretized as D-078, at the user's request after a red daily accent
reached the window borders.

- ✅ The Hyprland adapter ignores the daily accent.
- ✅ `Theme.colors.accent.frame` and `Theme.tokenColor` for rail chrome.
- Verified: the switch test, checks, the shitbox build, and a live apply.

## Phase 66 — The day's card stays in the terminal ✅

Concretized as D-079: only the terminal greeting takes the daily accent.

- ✅ Removed from the shell (`modules/dailyAccent`) and HyprFM.
- Verified: the HyprFM, switch, query and lint checks and the shitbox
  build.

## Phase 67 — The ornaments plugin, wired in ✅

Concretized as D-080; completes phase 62.

- ✅ Loaded by the generated config; options set at runtime by
  `rice-hyprland-theme` only while loaded; the corner SVG rendered and
  mirrored by the plugin.
- ✅ The shell overlay stands down while the plugin runs.
- Verified: the switch test, lint, the shitbox build, and a nested
  Hyprland end to end.

## Phase 68 — The shell's panels wear the window frame ✅

Concretized as D-081.

- ✅ `plates.panel = "window"`: gilt border and corner pieces on the
  launcher, dashboard, notification centre, switcher, wallpaper picker,
  satchel and polkit prompt.
- Verified: headless shots, checks and build.

## Phase 69 — Toasts are letters ✅

Concretized as D-082.

- ✅ `correspondence.settings.ceremony`: sealed envelope, opening,
  parchment in a copperplate hand, burnt away by `BurnEffect`.
- ✅ Toasts wear the window frame.
- ✅ Sparks and the `letter-burn` cue (D-083).
- Verified: headless sequence with the compiled shader, checks and build.

## Phase 70 — The lock is Chanis Gate ✅

Concretized as D-084; phase 2 of `docs/design/threshold-gate-vigil.md`.

- ✅ The painted gate with flickering candles, moonlight, medallions lit
  per character, a red refusal and an opening on success.
- ✅ The lock host holds the session lock for the theme's unlock.
- Next: the ascent to Sefirah Castle (phase 3), and its reverse on
  shutdown.
- Verified: headless preview frames, lint and build.

## Phase 71 — The ascent to Sefirah Castle ✅

Concretized as D-085; phase 3 of `docs/design/threshold-gate-vigil.md`.

- ✅ Boot climbs through the vortex into the hall; shutdown descends.
- ✅ The login fog lifts off the same hall.
- Open: the hall video at login needs QtMultimedia in the shell (D-057).
- Verified: checks, build, headless awakening. The splash is seen on the
  next boot.

## Phase 72 — The ascent at login, no shutdown splash ✅

Concretized as D-086, after the first real boot: the Plymouth climb lagged
and shutdown hung on the splash.

- ✅ The climb is now the login reveal (GPU), the splash is sigil and ring.
- ✅ Plymouth's shutdown/reboot units masked; the ring is a clean circle.
- Verified: checks, build, headless login climb.

## Phase 73 — No ascent; the laptop keeps its scale ✅

Concretized as D-087.

- ✅ The login climb and hall removed; the fog lifts onto the desktop.
- ✅ The built-in panel has a static Hyprland rule from the registry.

## Phase 74 — The control centre: controls and Wi-Fi ✅

Concretized as D-088; phase 1 of `docs/design/control-centre.md`.

- ✅ NetworkState on Quickshell.Networking (nmcli retired).
- ✅ Shared controls; the control-centre home, Wi-Fi and Bluetooth pages.
- ✅ Keyboard navigation through the popout.
- Verified: checks, headless keyboard run on real NetworkManager/BlueZ.

## Phase 75 — The control centre: Bluetooth ✅

Concretized as D-089; phase 2 of `docs/design/control-centre.md`.

- ✅ Discovery while the page is open; "My devices" and "Nearby".
- ✅ Pair (trust and connect after), cancel, forget, per-row failures.
- Verified: checks, headless discovery on real BlueZ; pairing untested.

## Phase 76 — The control centre: sound ✅

Concretized as D-090; phase 3 of `docs/design/control-centre.md`.

- ✅ Output and input devices, app volumes, the microphone.
- ✅ Live levels while the page is open.
- Verified: checks, headless with a silent test stream.
- Next: phase 4, power profiles, brightness and do-not-disturb.

## Phase 77 — The lock wears the desktop wallpaper ✅

Concretized as D-091; replaces phase 70's Chanis Gate.

- ✅ The live wallpaper as the lock backdrop, with a slow drift and dust
  motes, still under reduced motion.
- ✅ The right-aligned clock and passphrase again; a quiet fade on unlock.
- Verified: headless preview frames, lint, launcher build.

## Phase 78 — Sunless S0: the Soul Sea on the background layer ✅

Spike for the Shadow Slave theme (#96, #97); results in S0 of
`docs/design/shadow-slave-sunless.md`. No decision yet (S2 records it).

- ✅ `soul-sea.frag` ported to GLSL 440 and compiled by the runtime build;
  colours are uniforms, core loop culled outside the ring.
- ✅ Pointer arrives on bare workspaces and beside floating windows, not in
  tiled gaps (resize grab zone); fits "ripples on bare workspaces only".
- ✅ Half resolution at 30 fps costs 2.5 % of the render engine plus 1–3
  points of compositing; paused costs nothing.
- Verified: on shitbox, eDP-1, per-process `drm-engine-render`; lint.

## Phase 79 — Sunless S1: the theme exists ✅

Concretized as D-093; S1 of `docs/design/shadow-slave-sunless.md` (#98).

- ✅ `themes/shadow-slave` (Sunless): tokens, one white-flame light,
  radius 0, Cormorant Garamond / IBM Plex Sans, legacy palette.
- ✅ The still Soul Sea: `soul_sea.svg`, rendered at build; SVG
  wallpapers now render for any theme.
- ✅ Seven workspace cores (SVG disc, placeholder names).
- Verified: flake check (manifest validation, boot console contrast,
  lint); LoTM and Cyberpunk manifests unchanged; live switch on shitbox.
- Next: S2, the live wallpaper scene.

## Phase 80 — Sunless S2: the live Soul Sea ✅

Concretized as D-094; S2 of `docs/design/shadow-slave-sunless.md` (#99).

- ✅ `assets.wallpaperScene` (closed `kind` list, token-ref tints); the
  runtime's `SoulSea` + `WallpaperScene` on the bottom layer, awww's still
  underneath as the fallback.
- ✅ Cores follow workspaces; ripples on bare workspaces; shadow strings.
- ✅ Policy in `AmbientController`: still frame unless exposed, on AC, no
  fullscreen, motion allowed; pref `ambient setLiveWallpaper on|off`.
- Verified: flake check, lint, headless frames, live on shitbox (~4 % GPU).
- Next: S3, the Sunless lock variant.

## Phase 81 — Sunless S3: the lock ✅

Concretized as D-095; S3 of `docs/design/shadow-slave-sunless.md` (#101).

- ✅ `sunless` lock: clock in the black sun, Spell runes on the water, the
  full state table (typing, checking, refused, Caps Lock, unlock).
- ✅ Lock hosts lend runtime scenes by kind (`sceneComponents`); the still
  Soul Sea if the shader fails.
- ✅ Real Caps Lock for every lock variant (keyboard LEDs).
- Verified: headless frames of every state, dry-run, flake check, a real
  lock with wrong and right passwords. Suspend, hotplug and the kill test
  still to do.
- Next: S4, the Sunless Runes font.

## Phase 82 — LoTM live wallpaper P0: plates and the login draw ✅

Concretized as D-096; P0 of `docs/design/lotm-live-wallpaper.md` (#103,
under #100).

- ✅ `hall.jpg` and `vortex.jpg` from a committed Real-ESRGAN recipe;
  `wallpapers/CREDITS.md`.
- ✅ `assets.wallpaperWeights` with validation and negative cases; the
  theme index carries it.
- ✅ `wallpaper-restore` draws weighted at the first login after a boot;
  LoTM: hall 4, vortex 1.
- Verified: manifest-validation and theme-switch checks; 1000 simulated
  boots with awww stubbed (805 hall, 195 vortex); Cyberpunk's uniform
  draw unchanged.
- Next: P1, the plate shader spike (#104).

## Phase 83 — LoTM live wallpaper P2: the plate scene kind ✅

Concretized as D-097; P2 of `docs/design/lotm-live-wallpaper.md` (#105,
under #100).

- ✅ `kind = "plate"` with per-still entries (motion map, light, centre,
  shafts, tints) and validation with negative cases; `tokens.colors.scene`.
- ✅ `Plate.qml` over `plate.frag`; `WallpaperScene` plays the plate for
  the still on screen; `AmbientController` unmounts when there is none.
- ✅ LoTM: the hall and the vortex (its own green via scene colours).
- Verified: lint, manifest validation; the built shell headless with a
  private awww (hall, vortex, then a fan-art still unmounting); live GPU
  on shitbox against Soul Sea (hall 1.12×, vortex 1.0×).
- Next: P3, ambient layers, sky presets and the lock (#106).

## Phase 84 — LoTM live wallpaper P3: atmosphere, sky and lock ✅

Concretized as D-098; P3 of `docs/design/lotm-live-wallpaper.md` (#106,
under #100).

- ✅ A mounted plate keeps only the vignette from the ambient layers.
- ✅ Sky presets reach the plate: Crimson Moon tints its fog and light,
  real fog thickens it; no rain under the palace.
- ✅ Lock hosts lend `plate`; the LoTM lock runs it inside its drifting
  picture, with tints and points from `rice-lock-screen`.
- Verified: lint, manifest validation; headless shell under rain, full
  moon, fog and clear sky (`sky setMoon/setWeather` IPC); the launcher's
  exports for the hall, the vortex and a fan-art still; headless lock
  previews of both plates.
- Not yet verified: a real lock and unlock with a plate, suspend while
  locked.
- Later: the rain sound bed stays quiet under a plate too; the vortex
  was removed (too busy), so LoTM keeps the hall alone and every first
  login after a boot draws it.

## Phase 85 — Sunless S4: the Spell's runes ✅

Concretized as D-099, then D-100; S4 of
`docs/design/shadow-slave-sunless.md` (#96).

- ✅ D-099 built the twenty original runes into a font from SVG; the
  user then chose Elder Futhark, so D-100 removed that machinery.
- ✅ The Sunless lock writes Elder Futhark in Noto Sans Runic as text,
  with a blur-and-fade reveal; a dot when the font is missing.
- ✅ The Chained Isles island is kept in `assets/art/` for a later
  feature.
- Verified: manifest validation, lint, theme-switch, boot and query
  checks; headless lock frames with 1 (mid-reveal and settled), 12 and
  40 runes, with and without reduced motion; shitbox builds.
- Not yet verified: the real lock.
- Next: S5, popout threads; the boot phase (S8) is now planned in detail.

## Phase 86 — Sunless S5: the Spell's threads behind the popouts ✅

Concretized as D-101; S5 of `docs/design/shadow-slave-sunless.md` (#96).

- ✅ `widgets.bar.settings.popoutBackdrop` with validation and negative
  cases; `Effects.threadBackdrop` clamps it.
- ✅ `components/effects/ThreadField`: motes, threads, pointer reach,
  batched strokes, 20 fps, a still frame under reduced motion.
- ✅ `BarPopout` mounts it under a veil in every popout.
- ✅ Sunless: ash threads, white-flame reach, 36 motes, a 90 % veil
  (raised from 78 % by the AA check).
- Verified: lint and manifest validation; the built shell under headless
  sway with the control centre and power popouts open, frames apart in
  time (moving) and under reduced motion (pixel-identical); pointer
  reach with a scratch-faked pointer; contrast measured on frames; CPU
  with the field running, frozen and with an empty paint.
- Not yet verified: a real pointer and the cost on the live session.
- Next: S8b's splash and login moment (they share ThreadField), or S6.

## Phase 87 — Sunless S8b, boot half: the menu and the splash ✅

Concretized as D-102; steps 1–2 of S8b in
`docs/design/shadow-slave-sunless.md` (#96).

- ✅ `integration.boot.bullets`: glyphs instead of passphrase dots,
  rendered at build, picked at random per character.
- ✅ `menu.wallpaper` may be an SVG (rasterized at build).
- ✅ Sunless: the black sun sigil with seven cores, "[Speak your True
  Name.]", Elder Futhark runes as you type, the Soul Sea behind the
  boot menu, Cormorant Garamond in the initrd.
- Verified: manifest validation with negative cases, `rice-boot` (rune
  images), lint, theme-switch and query checks; Cyberpunk and LoTM
  manifests byte-identical; a NixOS VM running the splash with an
  initrd-like fontconfig (rest, prompt, typing, backspace); the menu
  wallpaper render; shitbox builds.
- Not yet verified: a real boot. shitbox boots `rice.theme = "lotm"`
  with no theme specialisations, so Sunless's boot shows only after
  switching the configured theme or enabling `rice.specialisations`.
- Next: S8b step 3, the login moment ("threads" awakening).

## Phase 88 — Sunless S8b, login half: the Spell greets you ✅

Concretized as D-103; step 3 of S8b in
`docs/design/shadow-slave-sunless.md` (#96).

- ✅ `widgets.awakening.settings.kind = "threads"` with a rune `ring`,
  validated with negative cases.
- ✅ `ThreadsAwakening`: threads gather, flare, runes write themselves,
  the title, then a burst outward onto the desktop.
- ✅ `ThreadField` gathering (`pull`, `gatherPoint`); `RuneRing`;
  `Motion.spellGather` / `spellWrite`.
- ✅ Sunless greets each login with "[Aspirant! Welcome to the Nightmare
  Spell.]".
- Verified: headless frame sequences for Sunless and LoTM (fog intact),
  reduced motion skipping it; lint, manifest validation.
- Not yet verified: a real login, and its cost on the live session.
- Next: S6 identity (wallpapers, workspace icons, preview) or S7 (the
  Spell speaks).

## Phase 89 — Sunless S6: identity ✅

Concretized as D-104; S6 of `docs/design/shadow-slave-sunless.md` (#96).

- ✅ The Crimson Spire as an original SVG still from a seeded generator
  (`assets/wallpapers/src/stills.py`); Forgotten Shore and Dark City
  were drafted and dropped by the user.
- ✅ `wallpaperScene.stills`: the Soul Sea scene plays only over its own
  still; the lock takes the scene's still; the first login after a boot
  opens on the Soul Sea.
- ✅ `preview.png` from the live shell.
- ✅ Workspace icons stay the cores and the region names stay (the
  user's choice).
- Verified: manifest validation with negative cases; the built shell
  headless over another still (scene held back) and the Soul Sea
  (running); lock still lookup; Cyberpunk and LoTM manifests identical.
- Next: S7, the Spell speaks.

## Phase 90 — Sunless S7: the Spell speaks ✅

Concretized as D-105; S7 of `docs/design/shadow-slave-sunless.md` (#96).

- ✅ Bar glance labels, OSD level names, `card` personas and greeting
  lines in the contract, with negative cases.
- ✅ Sunless: `[THREADS]`/`[ESSENCE]`, the seven ranks on the OSD, the
  dashboard in the Spell's words, Memory and waking-world toasts, a
  Spell line a day, the prompt, Neovim, the fastfetch rune sheet, and
  btop/bat/yazi/cava.
- Verified: checks (validation, query, prompt, neovim, tools, lint), the
  fastfetch card, the built shell headless (bar, OSD, toasts,
  dashboard).
- Not yet verified: a real terminal and Neovim session after a rebuild.
- Follow-up: neutral fallback titles in `DashboardGrid` (LoTM copy
  shows on Cyberpunk).
- Next: S8, chrome and motion (window borders, cursor; boot is done).

## Phase 91 — Sunless S8: chrome and the cursor ✅

Concretized as D-106; S8 of `docs/design/shadow-slave-sunless.md` (#96).

- ✅ Thread borders, the flame on focus with a colour fade, window
  shadows, group bar, popin window motion.
- ✅ The `sunless-flame` cursor, all twelve shapes from a generator.
- ✅ Boot was done in S8b (D-102, D-103).
- Verified: validation, the cursor build, shape renders, the adapter's
  Hyprland calls with a logging `hyprctl`.
- Not yet verified: a live Hyprland session on Sunless.
- Next: S9, sound and apps.

## Phase 92 — Sunless S9: sound and apps ✅

Concretized as D-107; S9 of `docs/design/shadow-slave-sunless.md` (#96).

- ✅ Five cues from sox recipes (Spell chime, warning, shadow step,
  lock, unlock), muted by default; the greeting plays the chime.
- ✅ VS Code, Spotify, Discord and Zen themed from the tokens.
- Verified: cue levels and spectrograms, tools check, the built shell
  playing cues through a logging player.
- The Sunless plan (S0–S9) is complete. Open: live checks on a real
  session (lock, boot, chrome, terminal). The follow-ups from D-105 and
  D-107 shipped as D-108 (plain dashboard fallback titles; Spotify's
  pressed button keeps the accent).
