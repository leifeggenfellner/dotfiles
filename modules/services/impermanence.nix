_: {
  flake.nixosModules.services-impermanence =
    { config, lib, ... }:
    let
      developSpecificDirs = [
        ".cache/bleep"
        ".cache/bloop"
        ".cache/coursier"
        ".cargo"
        # pipx: tool venvs and the command links pointing into them.
        ".local/bin"
        ".local/share/pipx"
        ".m2"
        ".npm"
        ".pulumi"
      ];
    in
    {
      environment.persistence."/persist" = {
        hideMounts = true;
        # GIO treats bind mounts of subdirectories as system internal and
        # refuses to trash on them; x-gvfs-trash opts back in, so files in
        # persisted folders trash to <folder>/.Trash-<uid> on /persist.
        allowTrash = true;
        directories = [
          "/etc/NetworkManager/system-connections"
          "/etc/ssh"
          "/opt/docker"
          "/var/lib/docker"
          "/var/lib/NetworkManager"
          "/var/lib/nixos"
          # Plymouth's boot-duration: the progress estimate for the next boot.
          "/var/lib/plymouth"
          "/var/lib/systemd/coredump"
          "/var/log"

          "/usr/systemd-placeholder"
        ];
        # A stable machine-id keeps one journal across boots (`journalctl -b -1`).
        files = [ "/etc/machine-id" ];
        users.leif = {
          directories = [
            "Documents"
            "Downloads"
            "Music"
            "Pictures"
            "Projects"
            "Sources"
            {
              directory = ".gnupg";
              mode = "0700";
            }
            {
              directory = ".ssh";
              mode = "0700";
            }
            {
              directory = ".claude";
              mode = "0700";
            }
            {
              directory = ".local/share/direnv";
              mode = "0700";
            }
            {
              directory = ".local/share/keyrings";
              mode = "0700";
            }
            ".config/wallpaper"
            ".cache/wallpaper-thumbs"
            {
              directory = ".local/state/rice";
              mode = "0700";
            }
            ".cache/fastfetch"
            ".local/share/swww"
          ]
          ++ (lib.optionals config.environment.desktop.develop developSpecificDirs);
        };
      };
    };
}
