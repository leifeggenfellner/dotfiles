# Theme glyph fonts (D-099): every packaged theme's
# `integration.fonts.glyphs` is built from its SVGs and installed, so a
# live `rice-switch` finds the next theme's fonts already there, as it
# finds its cursor (D-048).
_: {
  flake.nixosModules.rice-fonts =
    { lib, pkgs, config, ... }:
    let
      cfg = config.rice;
      themeLib = import ./_themes-lib.nix { inherit lib; };
      mkThemeManifest = import ./_manifest-lib.nix { inherit pkgs lib; };
      glyphFont = import ./_glyph-font.nix { inherit pkgs lib; };
      themeFonts = themeName: themeDir:
        let
          theme = import (themeDir + "/_theme.nix");
          inherit (mkThemeManifest { inherit themeName themeDir theme; }) validated;
        in
        assert validated; map glyphFont (theme.integration.fonts.glyphs or [ ]);
    in
    {
      config = lib.mkIf cfg.enable {
        fonts.packages = lib.concatLists (lib.mapAttrsToList themeFonts (themeLib.themePackages cfg));
      };
    };
}
