# Sunless (Shadow Slave) theme manifest source
# (contracts/theme-manifest.md). Pure data, no behaviour. The underscore
# prefix keeps import-tree from loading it as a flake-parts module.
#
# The desktop is the Soul Sea: a calm dark sea under a black sun, seven
# cores circling it. Everything is shadow and ash; the only light on
# screen is the white flame of the accent, and it marks attention.
# Coral (accent.tertiary / state.danger) is for danger only.
# Design brief: docs/design/shadow-slave-sunless.md; decisions D-093.
let
  bg = {
    base = "#0b0b0e"; # shadow
    mantle = "#08080b";
    sunken = "#060608";
    elevated = "#121217";
    surface1 = "#1a1a21";
    surface2 = "#24242c";
  };
  fg = {
    primary = "#d8d5ce"; # ash
    muted = "#8e8b93";
    subtle = "#5b5962"; # hints and rune names only, never values
  };
  accent = {
    primary = "#f4efe4"; # white flame: the one light
    secondary = "#b9b3a6"; # cold ash
    tertiary = "#a3202f"; # Crimson Spire, danger only
  };
  state = {
    ok = "#7e9a86";
    warn = "#c2a15a";
    danger = "#c7313f";
    info = "#7f8fa8";
  };

  # "#rrggbb" → "rrggbb" for the legacy palette key space.
  strip = c: builtins.substring 1 6 c;

  # Seven workspaces, one per Shadow Core, named for regions of the
  # Dream Realm (the user kept them in S6, and kept plain cores over
  # rune icons). Every core is the same disc, an SVG rather than a glyph so it sits on whole pixels in
  # the slot (26 − 14) / 2; the runtime dims idle cores by opacity.
  core = id: label: { inherit id label; icon = "icons/core.svg"; };
in
{
  meta = {
    name = "shadow-slave";
    displayName = "Sunless";
    version = "0.1.0";
    schemaVersion = 2;
  };

  tokens = {
    colors = { inherit bg fg accent state; };

    typography = {
      # Cormorant Garamond is the Spell's voice and the clock; IBM Plex
      # Sans sets every real label and value. Both come from
      # google-fonts (programs/fonts.nix).
      families = {
        display = "Cormorant Garamond";
        sans = "IBM Plex Sans";
        mono = "JetBrainsMono Nerd Font";
      };
      sizes = {
        small = 10;
        body = 13;
        bar = 14;
        heading = 18;
        icon = 18;
      };
      weights = {
        regular = 400;
        medium = 500;
        bold = 700;
      };
    };

    metrics = {
      # Square shadow: no rounding (D-093). Fall back to 2 if a runtime
      # component clips.
      radius = {
        small = 0;
        medium = 0;
        large = 2;
      };
      space = {
        xs = 4;
        sm = 8;
        md = 12;
        lg = 16;
      };
      bar = {
        height = 36;
        margin = 6;
        spacing = 10;
        opacity = 0.92;
      };
      workspaces = {
        slotSize = 26;
        ringExpansion = 4;
        iconSize = 14;
        iconSourceSize = 48;
      };
      dashboard = {
        columnCount = 12;
        compactBreakpoint = 1120;
        sidebarRatio = 0.46;
        sidebarMinWidth = 360;
        sidebarMaxWidth = 560;
        mainMinWidth = 440;
        epigraphMinHeight = 112;
        defaultMinHeight = 180;
      };
    };

    # One light: only the focused border carries the flame. Unfocused
    # borders sink into the shadow.
    chrome = {
      border = {
        active = [ "accent.primary" ];
        inactive = [ "bg.surface1" ];
        angle = 0;
        width = 2;
      };
      rounding = 0;
    };

    motion = {
      # Shadow Dance: windows gather out of darkness, workspaces cut
      # by fading rather than sliding.
      durations = {
        fast = 140;
        base = 220;
        slow = 380;
        overlay = 260;
        ceremonial = 900;
      };
      easings = {
        standard = "OutCubic";
        enter = "OutQuint";
        exit = "InCubic";
        emphasis = "OutExpo";
      };
      intensity = "calm";
      compositor = {
        windowsIn = "popin 96%";
        windowsOut = "popin 98%";
        workspaces = "fade";
        layers = "fade";
        borderFade = "off";
      };
      # The runtime governor still pauses ambience on battery,
      # fullscreen and reduced motion (D-021).
      ambient = true;
      enabled = true;
    };

    # Until the live Soul Sea lands (S2): a thin ash mist on the water
    # and a deep vignette.
    effects.layers = [
      { type = "fog"; tint = "fg.subtle"; opacity = 0.06; speed = 0.4; band = "bottom"; }
      { type = "vignette"; tint = "bg.sunken"; opacity = 0.5; }
    ];

    # Near a full moon the Crimson Spire shows at the edges.
    effects.presets = [
      { when = "fullMoon"; window = 1.5; tints.vignette = "accent.tertiary"; }
    ];
  };

  assets = {
    # root is set by mkThemeManifest. The Sunless lock (D-095): the Soul
    # Sea with the clock in the sun and the passphrase as runes.
    lockscreenVariant = "sunless";
    # The live Soul Sea (D-094): the runtime's soul-sea scene over the
    # still soul_sea.svg, which shows whenever the scene can't run.
    # Ash corona and idle cores, the white flame for the lit core,
    # crimson for a refused unlock (S3).
    wallpaperScene = {
      kind = "soul-sea";
      tints = { corona = "fg.primary"; core = "accent.primary"; danger = "accent.tertiary"; };
      # Only over its own still (D-104): the other stills show as they are.
      stills = [ "soul_sea.png" ];
    };
    # The first login after a boot always opens on the Soul Sea, where
    # the Spell's greeting is centred (D-096, D-103); the other stills
    # are in the picker.
    wallpaperWeights = { "soul_sea.png" = 1; };
  };

  # Rebuild-time surfaces (D-012), for the configured theme.
  integration = {
    # Entering the Spell, boot half (S8b, D-102): the Limine menu over the
    # Soul Sea, then the black sun with its seven cores while the
    # passphrase is written in Elder Futhark, one rune per character.
    boot = {
      sigil = ./assets/boot/black_sun.svg;
      promptLabel = "[Speak your True Name.]";
      font = ./assets/boot/CormorantGaramond-MediumItalic.ttf;
      bullets = {
        font = ./assets/boot/NotoSansRunic-Futhark.ttf;
        glyphs = "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ";
      };
      menu = {
        wallpaper = ./assets/wallpapers/soul_sea.svg;
        branding = "The Nightmare Spell";
      };
    };
  };

  # Per-widget configuration (contracts/widget-contract.md tier 2).
  widgets = {
    # The Spell's weave behind every bar popout (S5, D-101): ash motes
    # and threads, reaching for the pointer in the white flame. The veil
    # is 90 %, not the 78 % first chosen: at 78 % fg.muted fell to 3.2:1
    # over a full-strength thread (AA needs 4.5:1).
    bar.settings.popoutBackdrop = {
      kind = "threads";
      tint = "fg.primary";
      reach = "accent.primary";
      veil = 0.90;
      count = 36;
    };

    # Entering the Spell, login half (S8b, D-103): threads gather into
    # the black sun's place, it flares, the Elder Futhark writes itself
    # around it, and everything bursts outward onto the Soul Sea.
    awakening.settings = {
      kind = "threads";
      title = "[Aspirant! Welcome to the Nightmare Spell.]";
      hold = 700;
      lift = 1100;
      ring = {
        glyphs = "ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ";
        family = "Noto Sans Runic";
      };
    };

    workspaces.settings.items = [
      (core 1 "Forgotten Shore")
      (core 2 "Dark City")
      (core 3 "Crimson Spire")
      (core 4 "Chained Isles")
      (core 5 "Tomb of Ariel")
      (core 6 "Godgrave")
      (core 7 "Bastion")
    ];
  };

  # Legacy palette bridge (D-012): GTK/Qt/hyprlock/Hyprland recolour
  # from this theme. Accent trick as in the other themes: mauve/blue/
  # sapphire carry the flame, the cold ash and the crimson.
  palette.legacy = {
    base = strip bg.base;
    mantle = strip bg.mantle;
    crust = strip bg.sunken;
    surface0 = strip bg.elevated;
    surface1 = strip bg.surface1;
    surface2 = strip bg.surface2;
    text = strip fg.primary;
    subtext1 = "b5b2ac";
    subtext0 = strip fg.muted;
    overlay2 = "76747c";
    overlay1 = strip fg.subtle;
    overlay0 = "55525b"; # console colour 8 needs 2.5:1 on crust
    red = strip state.danger;
    green = strip state.ok;
    yellow = strip state.warn;
    blue = strip accent.secondary;
    mauve = strip accent.primary;
    sapphire = strip accent.tertiary;
    sky = strip state.info;
    maroon = "8f2a35";
    peach = "b98a6a";
    teal = "6f9a94";
    lavender = "9a96b0";
    pink = "b07a86";
    flamingo = "c4a39d";
    rosewater = "e6dfd6";
  };
}
