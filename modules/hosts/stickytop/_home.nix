{ lib, config, osConfig, ... }:
let
  inherit (osConfig.environment.desktop) monitors;
in
{
  program.hyprlock.defaultMonitor = monitors.laptop.name;

  # Nix MCP server for eca sessions, scoped to this flake.
  program.eca.nixMcp = {
    enable = true;
    roots = [ "${config.home.homeDirectory}/Sources/dotfiles" ];
  };

  service = lib.mkMerge [
    {
      hypridle = {
        dpms = true;
        suspend = true;
      };
    }
  ];
}
