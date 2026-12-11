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

  # The Spell's own lines (S7, D-105): the terminal greeting shows one a
  # day, Neovim's start screen one at random. Original lines in the
  # Spell's bracketed voice.
  spellLines = [
    "[Aspirant! Welcome to the Nightmare Spell.]"
    "[You have survived another night.]"
    "[Your Shadow stirs.]"
    "[Essence restored.]"
    "[A new Nightmare is approaching.]"
    "[The Spell is watching.]"
    "[Your soul resonates with the darkness.]"
  ];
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
    # Window chrome (S8, D-106): square frames of thin thread. The
    # focused window is outlined in the white flame, which kindles as the
    # border colour fades (Hyprland's border animation, D-106); the rest
    # fade to a dark thread. Every window
    # casts a soft black shadow into the Soul Sea.
    chrome = {
      border = {
        active = [ "accent.primary" "fg.muted" ];
        inactive = [ "bg.surface1" "bg.sunken" ];
        angle = 135;
        width = 1;
      };
      rounding = 0;
      shadow = { color = "bg.sunken"; range = 22; power = 3; offset = [ 0 6 ]; };
      groupbar = {
        active = [ "accent.primary" ];
        inactive = [ "bg.surface1" "bg.elevated" ];
        text = "bg.sunken";
        textInactive = "fg.muted";
        font = "mono";
      };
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
      # Windows gather out of the dark and dissolve back into it (popin
      # from 88 %); the border colour fades on focus (no borderFade).
      compositor = {
        windowsIn = "popin 88%";
        windowsOut = "popin 94%";
        workspaces = "fade";
        layers = "fade";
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
    # A sparse cue set (S9, D-107), muted by default like every theme's
    # sound (D-024). Recipes in assets/sounds/src.
    sounds = {
      notification = "sounds/spell-chime.wav";
      notification-critical = "sounds/spell-warning.wav";
      spell = "sounds/spell-chime.wav";
      workspace = "sounds/shadow-step.wav";
      lock = "sounds/lock.wav";
      unlock = "sounds/unlock.wav";
    };
    # The live Soul Sea (D-094): the runtime's soul-sea scene over the
    # still soul_sea.svg, which shows whenever the scene can't run.
    # Ash corona and idle cores, the white flame for the lit core,
    # crimson for a refused unlock (S3).
    wallpaperScene = {
      kind = "soul-sea";
      tints = { corona = "fg.primary"; core = "accent.primary"; danger = "accent.tertiary"; };
      # Over every still (D-109): with Sunless the Soul Sea is always the
      # wallpaper. soul_sea.png stays first, the lock's still (D-104).
      stills = [ "soul_sea.png" "crimson_spire.png" ];
    };
    # The first login after a boot always opens on the Soul Sea, where
    # the Spell's greeting is centred (D-096, D-103); the other stills
    # are in the picker.
    wallpaperWeights = { "soul_sea.png" = 1; };
  };

  # Rebuild-time surfaces (D-012), for the configured theme.
  integration = {
    # Terminal tools (D-051, S7) and apps (D-059, S9) themed from these
    # tokens.
    tools = [ "btop" "bat" "yazi" "cava" "vscode" "spotify" "discord" "zen" ];

    # Cursor (D-048), S8: ash shapes outlined in black, a white-flame
    # point at every hotspot (assets/cursor/src/cursors.py writes them).
    cursor = {
      name = "sunless-flame";
      size = 24;
      shapes =
        let
          tip = [ 0.0938 0.0938 ];
          mid = [ 0.5 0.5 ];
          shape = name: hotspot: { svg = ./assets/cursor + "/${name}.svg"; inherit hotspot; };
        in
        {
          default = shape "default" tip;
          pointer = shape "pointer" tip;
          progress = shape "progress" tip;
          text = shape "text" mid;
          wait = shape "wait" mid;
          ns-resize = shape "ns-resize" mid;
          ew-resize = shape "ew-resize" mid;
          nwse-resize = shape "nwse-resize" mid;
          nesw-resize = shape "nesw-resize" mid;
          move = shape "move" mid;
          crosshair = shape "crosshair" mid;
          not-allowed = shape "not-allowed" mid;
        };
    };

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

    # The Spell speaks (S7, D-105). Every label sits beside the real
    # value, never instead of it.
    system.settings.labels = { network = "[THREADS]"; battery = "[ESSENCE]"; };
    # The 36 px bar has no room for a stacked date (D-109).
    clock.settings.layout = "inline";
    # The seven ranks of the Awakened, lowest first, beside the OSD's
    # real percentage.
    osd.settings.levels = [ "Dormant" "Awakened" "Ascended" "Transcendent" "Supreme" "Sacred" "Divine" ];
    # The dashboard in the Spell's words; real values stay beneath.
    epigraph.settings = { title = "The Spell"; lines = spellLines; };
    weather.settings = { title = "The Waking World"; unavailableText = "[The waking world is hidden from you.]"; };
    calendar.settings = { title = "Days Awake"; moonLabel = "The moon over the waking world"; };
    "session-lock".settings = { title = "The Soul Sea"; hint = "[Return to the Soul Sea.]"; };
    meters.settings = {
      title = "[Attributes]";
      labels = {
        cpu = { title = "Essence"; plain = "CPU"; };
        memory = { title = "Soul"; plain = "RAM"; };
        temperature = { title = "Corruption"; plain = "temperature"; };
        disk = { title = "Memories"; plain = "disk /"; };
      };
      calmText = "[stable]";
      dangerText = "[the Corruption spreads]";
    };
    # Toasts stay plain cards; chosen apps speak in the Spell's voice
    # beside their real name, summary and actions (D-056, D-105).
    correspondence.settings.personas = [
      { apps = [ "grimblast" ]; label = "[Memory: Captured Vision.]"; variant = "card"; }
      {
        apps = [ "discord" "vesktop" "slack" "signal" "telegram" "org.telegram.desktop" "element" "whatsapp" ];
        label = "[A message from the waking world.]";
        variant = "card";
      }
    ];
    terminal.settings = {
      greeting.lines = spellLines;
      commandNotFound.format = "[Unknown rune: {command}.]";
      # Starship (D-050): the region beside the workspace number, the git
      # counts as Memories, a failed command beside its real exit code.
      prompt = {
        workspace = {
          catalog = "widgets.workspaces.settings.items";
          glyph = "◉";
          format = "{glyph} {label} {id}";
        };
        git.label = "Memories";
        failure.label = "Nightmare failed";
      };
      neovim = {
        colorscheme = true;
        start = {
          title = "The Nightmare Spell";
          epigraphs = spellLines;
          recentLabel = "Recent Memories";
        };
      };
      # fastfetch as the rune sheet (D-051): the black sun, each row's
      # rune name beside its real key.
      fastfetch = {
        title = "Runes";
        logo = "boot/black_sun.svg";
        labels = {
          user = "Name";
          distro = "Aspect";
          kernel = "Rank";
          uptime = "Awakened";
          shell = "Class";
          mem = "Essence";
          pkgs = "Memories";
        };
      };
    };

    # Entering the Spell, login half (S8b, D-103): threads gather into
    # the black sun's place, it flares, the Elder Futhark writes itself
    # around it, and everything bursts outward onto the Soul Sea.
    awakening.settings = {
      kind = "threads";
      title = "[Aspirant! Welcome to the Nightmare Spell.]";
      sound = "spell";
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
