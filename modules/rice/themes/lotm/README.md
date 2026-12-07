# LOTM Theme Scaffold

Initial planned files:

- `pathways.nix`: pathway definitions and workspace mapping.
- `hyprland.nix`: generated Hyprland settings from pathway metadata.
- `quickshell.nix`: generated runtime data for Quickshell.

Start with 3-5 pathways, then expand.

## Live wallpaper (#100)

The first login after each boot shows `hall.jpg` (D-096), a painted
plate with motion over it: fog, breathing light, shafts and motes
(D-097). While it runs, the ambient fog, embers and rain step aside; the
Crimson Moon and real fog reach the scene's own fog instead, and the lock
wears the same plate (D-098). Any other wallpaper stays still.

- Plates and their sources: `assets/wallpapers/`, `assets/wallpapers/src/`
  (`render.sh` upscales, `motion.py` builds the motion maps).
- Credits: `assets/wallpapers/CREDITS.md`.
- Plan and measurements: `docs/design/lotm-live-wallpaper.md`.
