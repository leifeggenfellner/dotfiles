_: {
  flake.homeModules.scripts =
    { pkgs, lib, config, osConfig, ... }:
    let
      inherit (osConfig.environment.desktop) monitors;
      lockPriority =
        let
          prio = osConfig.environment.desktop.lockMonitorPriority;
        in
        map (key: monitors.${key}.desc) (builtins.filter (k: monitors ? ${k}) prio);

      countdown-timer = pkgs.callPackage ./_countdown-timer.nix { inherit pkgs; };
      gen-ssh-key = pkgs.callPackage ./_gen-ssh-key.nix { inherit pkgs; };
      run-rdp = pkgs.callPackage ./_run-rdp.nix { inherit pkgs; };
      lock-screen = pkgs.callPackage ./_lock-screen.nix {
        inherit pkgs lib;
        monitorPriority = lockPriority;
        inherit (config.theme.style) accentPrimary opacityLockscreen;
      };
      gum-scripts = pkgs.callPackage ./_gum-scripts.nix {
        inherit pkgs;
        inherit (config) colorScheme;
      };
      wallpaper-picker = pkgs.callPackage ./_wallpaper-picker.nix {
        inherit pkgs;
        wallpaperDir = "$HOME/Pictures/wallpapers";
      };
    in
    {
      home.packages =
        [
          countdown-timer
          gen-ssh-key
          lock-screen
          run-rdp
          wallpaper-picker

          gum-scripts.system-cleanup
          gum-scripts.project-launcher
          gum-scripts.gswitch
          gum-scripts.cm
          gum-scripts.gadd
          gum-scripts.glog
        ]
        ++ (pkgs.sxm.scripts or [ ]);
    };
}
