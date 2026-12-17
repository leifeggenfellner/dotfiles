{ pkgs }:
let
  inherit (pkgs) lib;

  # Leaves a theme's compositor motion may override (D-047), and the
  # baseline leaf each one inherits from in the generated config.
  baseline = import ../../programs/hyprland/_animations.nix;
  overridable = {
    windowsIn = "windowsIn";
    windowsOut = "windowsOut";
    windowsMove = "windowsMove";
    fadeIn = "fade";
    fadeOut = "fade";
    workspaces = "workspaces";
    layersIn = "layersIn";
    layersOut = "layersOut";
    borderangle = "borderangle";
    border = "border";
  };
  baselineFor = source:
    lib.findFirst (a: a.leaf == source) (throw "baseline animation '${source}' missing") baseline.animation;
  # Re-applied before every theme's overrides, so switching to a theme
  # without compositor motion restores the generated config's values.
  baselineLua = lib.concatStrings (lib.mapAttrsToList
    (leaf: source:
      let a = baselineFor source; in
      "hl.animation({ leaf = ${builtins.toJSON leaf}, enabled = ${lib.boolToString a.enabled}, speed = ${toString a.speed}, bezier = ${builtins.toJSON a.bezier}"
      + lib.optionalString (a ? style) ", style = ${builtins.toJSON a.style}"
      + " })\n")
    overridable);

  # Group-bar chrome every apply starts from (D-049), as in the generated
  # config, so a theme without `tokens.chrome.groupbar` restores it.
  chrome = (import ../../programs/hyprland/_chrome.nix).groupbar;
  chromeLua = "hl.config({ group = { groupbar = { col = { active = ${builtins.toJSON chrome.col.active}, inactive = ${builtins.toJSON chrome.col.inactive} }, "
    + "text_color = ${builtins.toJSON chrome.text_color}, text_color_inactive = ${builtins.toJSON chrome.text_color_inactive}, "
    + "font_family = ${builtins.toJSON chrome.font_family} } } })\n";

  # Themes without `integration.cursor` get the base style's cursor
  # (what the generated config shows before any rice theme, D-048).
  baseStyle = import ../../themes/_style.nix;

  # Window shape every apply starts from (D-072): the generated config's
  # rounding, border width and shadow, so a theme without
  # `tokens.chrome.rounding`, `border.width` or `shadow` restores them.
  inherit (import ../../programs/hyprland/_chrome.nix) shadow;
  shapeLua = "hl.config({ general = { border_size = ${toString baseStyle.border_width} }, "
    + "decoration = { rounding = ${toString baseStyle.rounding}, shadow = { enabled = ${lib.boolToString shadow.enabled}, "
    + "range = ${toString shadow.range}, render_power = ${toString shadow.render_power}, "
    + "color = ${builtins.toJSON shadow.color}, offset = ${builtins.toJSON shadow.offset} } } })\n";
in
# The script lives in ./_rice-hyprland-theme.sh (D-110). The preamble
  # below hands it the baseline data, and the shared library comes next so
  # its functions exist before the script body runs.
pkgs.writeShellApplication {
  name = "rice-hyprland-theme";
  runtimeInputs = [ pkgs.jq pkgs.hyprland pkgs.coreutils ];
  text = ''
    baseline_lua=${lib.escapeShellArg baselineLua}
    chrome_lua=${lib.escapeShellArg chromeLua}
    shape_lua=${lib.escapeShellArg shapeLua}
    base_cursor_name=${lib.escapeShellArg baseStyle.cursor_name}
    base_cursor_size=${lib.escapeShellArg (toString baseStyle.cursor_size)}
  ''
  + builtins.readFile ./_active-manifest-lib.sh
  + builtins.readFile ./_rice-hyprland-theme.sh;
}
