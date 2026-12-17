{ pkgs }:
let
  hyprlandTheme = import ./_hyprland-theme-adapter.nix { inherit pkgs; };
  hyprfmTheme = import ./_hyprfm-theme-adapter.nix { inherit pkgs; };
  # The script lives in ./_rice-switch.sh (D-110).
  riceSwitch = pkgs.writeShellApplication {
    name = "rice-switch";
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
      pkgs.util-linux
      pkgs.procps
      pkgs.quickshell
      hyprlandTheme
      hyprfmTheme
    ];
    text = builtins.readFile ./_rice-switch.sh;
  };
in
{
  inherit hyprlandTheme hyprfmTheme riceSwitch;
}
