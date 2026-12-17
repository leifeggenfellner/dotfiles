# HyprFM colours from the active theme (D-055). Writes
# $XDG_CONFIG_HOME/hyprfm/themes/rice.toml, which HyprFM watches and
# reloads live; the rice-hyprfm module points config.toml at it. Does
# nothing where HyprFM has no config directory (not installed or never
# set up), so rice-switch can call it on every host.
{ pkgs }:
let
  # Adwaita's folder-shaped places icons, recoloured at run time. They
  # share one set of blues; trash, network and server icons keep theirs.
  folders = pkgs.runCommand "rice-hyprfm-folders" { } ''
    mkdir -p "$out"
    cp ${pkgs.adwaita-icon-theme}/share/icons/Adwaita/scalable/places/{folder,folder-*,user-home,user-desktop,user-bookmarks}.svg "$out"/
  '';
in
# The script lives in ./_rice-hyprfm-theme.sh (D-110), with the shared
  # library prepended.
pkgs.writeShellApplication {
  name = "rice-hyprfm-theme";
  runtimeInputs = [ pkgs.jq pkgs.coreutils pkgs.gnused ];
  text = ''
    folders_dir=${folders}
  ''
  + builtins.readFile ./_active-manifest-lib.sh
  + builtins.readFile ./_rice-hyprfm-theme.sh;
}
