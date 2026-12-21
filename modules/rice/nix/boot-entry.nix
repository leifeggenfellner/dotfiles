_: {
  flake.nixosModules.rice-boot-entry =
    { lib, pkgs, config, ... }:
    let
      cfg = config.rice;
      user = cfg.specialisations.bootFollowsUser;
      limine = config.boot.loader.limine;
      specialisationThemes = lib.filter
        (theme: config.specialisation ? "${cfg.specialisations.prefix}${theme}")
        (lib.unique (cfg.specialisations.themes ++ lib.attrNames cfg.themes));
      pointer = "${config.users.users.${user}.home}/.local/state/rice/active";
      limineDir = if limine.efiSupport then "${config.boot.loader.efi.efiSysMountPoint}/limine" else "/boot/limine";
      configFile = pkgs.writeText "rice-boot-entry.json" (builtins.toJSON {
        limineConf = "${limineDir}/limine.conf";
        inherit pointer;
        baseTheme = cfg.theme;
        specialisations = lib.genAttrs specialisationThemes (theme: "${cfg.specialisations.prefix}${theme}");
      });
      riceBootEntry = pkgs.writeShellApplication {
        name = "rice-boot-entry";
        text = ''
          exec ${pkgs.python3}/bin/python3 ${./_rice-boot-entry.py} --config ${configFile} "$@"
        '';
      };
    in
    {
      config = lib.mkIf (cfg.enable && cfg.specialisations.enable && user != null) {
        assertions = [
          {
            assertion = limine.enable;
            message = "rice.specialisations.bootFollowsUser needs boot.loader.limine.";
          }
          {
            assertion = !limine.enrollConfig;
            message = "rice.specialisations.bootFollowsUser rewrites limine.conf, which breaks an enrolled config hash.";
          }
        ];

        environment.systemPackages = [ riceBootEntry ];

        boot.loader.limine.extraInstallCommands = ''
          ${lib.getExe riceBootEntry} || echo "rice-boot-entry: could not retarget the default boot entry" >&2
        '';

        systemd.paths.rice-boot-entry = {
          wantedBy = [ "multi-user.target" ];
          pathConfig.PathChanged = pointer;
        };

        systemd.services.rice-boot-entry = {
          description = "Point the default boot entry at the active rice theme";
          wantedBy = [ "multi-user.target" ];
          unitConfig.RequiresMountsFor = limineDir;
          serviceConfig = {
            Type = "oneshot";
            ExecStart = lib.getExe riceBootEntry;
          };
        };
      };
    };
}
