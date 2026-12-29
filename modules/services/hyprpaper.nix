_: {
  flake.homeModules.services-hyprpaper =
    { lib, pkgs, osConfig, ... }:
    let
      inherit (osConfig.environment.desktop.theme) wallpaper;
      awww = "${pkgs.awww}/bin/awww";
      wallpaper-apply = import ../rice/nix/_wallpaper-package.nix { inherit pkgs awww; };

      # Boot-time wallpaper: on the first start after each boot, a random
      # pick from the active rice theme's wallpapers. Otherwise the
      # persisted path, with rice-aware
      # recovery when it went stale (store paths in the persist file
      # die on rebuild+GC — the assets hash changes whenever any theme
      # asset does; nh clean collects the old one). Recovery mirrors
      # rice-switch (D-019): basename re-match against the ACTIVE
      # theme's current wallpaper list, else the theme's remembered
      # prefs entry, else its first wallpaper, else the Nix default.
      wallpaper-restore = pkgs.writeShellScriptBin "wallpaper-restore" ''
        set -euo pipefail
        JQ=${pkgs.jq}/bin/jq
        PERSIST_FILE="$HOME/.config/wallpaper/current"
        DEFAULT="${wallpaper}"

        WALLPAPER_RESTORED_MARKER="''${XDG_RUNTIME_DIR:-/tmp}/wallpaper-restored-''${HYPRLAND_INSTANCE_SIGNATURE:-none}"
        rm -f "$WALLPAPER_RESTORED_MARKER"
        trap 'touch "$WALLPAPER_RESTORED_MARKER"' EXIT

        # Start daemon if not running, then wait until it answers
        # (a fixed grace period races a cold multi-monitor boot).
        ${awww}-daemon 2>/dev/null &
        disown
        for _ in $(seq 1 50); do
          ${awww} query >/dev/null 2>&1 && break
          sleep 0.1
        done

        SAVED=""
        if [ -f "$PERSIST_FILE" ]; then
          SAVED=$(cat "$PERSIST_FILE")
        fi

        INDEX="$HOME/.config/rice/themes.json"
        POINTER="''${XDG_STATE_HOME:-$HOME/.local/state}/rice/active"
        PREFS="''${XDG_STATE_HOME:-$HOME/.local/state}/rice/prefs.json"
        NAME=""
        if [ -r "$INDEX" ]; then
          [ -r "$POINTER" ] && NAME=$(cat "$POINTER")
          if [ -z "$NAME" ] || ! $JQ -e --arg n "$NAME" '.themes[$n]' "$INDEX" >/dev/null 2>&1; then
            NAME=$($JQ -r '.default // empty' "$INDEX")
          fi
        fi

        # First start after a boot: a random wallpaper from the active
        # theme's list, avoiding the last one when there is a choice.
        # Later logins in the same boot keep it (keyed on the boot id).
        WP=""
        BOOT_FILE="$HOME/.config/wallpaper/boot-id"
        BOOT_ID=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null || true)
        if [ -n "$NAME" ] && [ -n "$BOOT_ID" ] && [ "$(cat "$BOOT_FILE" 2>/dev/null || true)" != "$BOOT_ID" ]; then
          # A theme with draw weights (D-096) draws only from those,
          # weighted, and may repeat; otherwise a uniform draw.
          mapfile -t WEIGHTED < <($JQ -r --arg n "$NAME" \
            '.themes[$n] as $t | ($t.wallpaperWeights // {}) as $w
             | $t.wallpapers // [] | .[]
             | (split("/") | last) as $b
             | select(($w[$b] | type) == "number" and $w[$b] > 0)
             | "\($w[$b])\t\(.)"' "$INDEX" \
            | while IFS=$'\t' read -r weight f; do [ -f "$f" ] && printf '%s\t%s\n' "$weight" "$f"; done)
          if [ "''${#WEIGHTED[@]}" -gt 0 ]; then
            TOTAL=0
            for e in "''${WEIGHTED[@]}"; do TOTAL=$((TOTAL + ''${e%%$'\t'*})); done
            ROLL=$((RANDOM % TOTAL))
            for e in "''${WEIGHTED[@]}"; do
              weight=''${e%%$'\t'*}
              if [ "$ROLL" -lt "$weight" ]; then WP=''${e#*$'\t'}; break; fi
              ROLL=$((ROLL - weight))
            done
          else
            mapfile -t CHOICES < <($JQ -r --arg n "$NAME" --arg cur "$SAVED" \
              '($cur | split("/") | last) as $b | .themes[$n].wallpapers // [] | map(select((split("/") | last) != $b)) | .[]' "$INDEX" \
              | while IFS= read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done)
            if [ "''${#CHOICES[@]}" -gt 0 ]; then
              WP="''${CHOICES[RANDOM % ''${#CHOICES[@]}]}"
            fi
          fi
          mkdir -p "$(dirname "$BOOT_FILE")"
          printf '%s\n' "$BOOT_ID" > "$BOOT_FILE"
        fi

        if [ -n "$WP" ]; then
          :
        elif [ -n "$SAVED" ] && [ -f "$SAVED" ]; then
          WP="$SAVED"
        else
          # Persisted path is gone — recover through the rice state
          # (skipped gracefully on non-rice hosts: no index, no jq run).
          if [ -r "$INDEX" ]; then
            if [ -n "$NAME" ]; then
              if [ -n "$SAVED" ]; then
                WP=$($JQ -r --arg n "$NAME" --arg b "$(basename "$SAVED")" \
                  '.themes[$n].wallpapers[] | select(endswith("/" + $b))' "$INDEX" | head -n1)
              fi
              if { [ -z "$WP" ] || [ ! -f "$WP" ]; } && [ -r "$PREFS" ]; then
                WP=$($JQ -r --arg n "$NAME" '.wallpapers[$n] // empty' "$PREFS")
              fi
              if [ -z "$WP" ] || [ ! -f "$WP" ]; then
                WP=$($JQ -r --arg n "$NAME" '.themes[$n].wallpapers[0] // empty' "$INDEX")
              fi
            fi
          fi
        fi
        if [ -z "$WP" ] || [ ! -f "$WP" ]; then
          WP="$DEFAULT"
        fi

        ${wallpaper-apply}/bin/wallpaper-apply "$WP" fade 1.0
        printf '%s\n' "$WP" > "$WALLPAPER_RESTORED_MARKER"
      '';
    in
    {
      config = lib.mkIf (osConfig.environment.desktop.windowManager == "hyprland") {
        home.packages = [
          pkgs.awww
          wallpaper-apply
          wallpaper-restore
        ];
      };
    };
}
