# Sunless Theme (Shadow Slave)

The third bundled theme, drawn from the web novel *Shadow Slave*. The
desktop is the inside of Sunny's soul, **the Soul Sea**: a calm dark sea
under a black sun that gives no light, with seven Shadow Cores circling
it. Everything is shadow and ash. The only light on screen is the white
flame of the accent, and it marks where your attention is.

Package dir `shadow-slave`, display name **Sunless**. Design brief and
phase plan: `docs/design/shadow-slave-sunless.md`; decisions D-093.

Rules the theme keeps:

- **One light.** Only `accent.primary` (white flame) glows: the focused
  border, the active core, the caret. Coral (`accent.tertiary`,
  `state.danger`) is for danger only, never decoration.
- **Square.** Radii are 0 (`large` is 2).
- **Labels beside real values.** The Spell's voice is flavour; the plain
  value is always written out.
- **Art is geometric and typographic**, drawn as SVG in the repo. Any
  real image must be redistributable (CC0, CC BY credited here, or the
  user's own). No official covers, manhwa panels or fan art.

What it stresses against the other two themes:

- an SVG wallpaper rendered by the build (D-093), not a committed raster
- radius 0 throughout, and Cormorant Garamond in a 36 px bar
- next: a runtime-owned live wallpaper scene (S2) and a third lock
  variant (S3)

It has tokens, four stills (the Soul Sea live, D-094/D-104), seven
workspace cores named for regions, its lock, popout threads, boot splash
and login greeting. Fonts come from `google-fonts`
(`modules/programs/fonts.nix`).
