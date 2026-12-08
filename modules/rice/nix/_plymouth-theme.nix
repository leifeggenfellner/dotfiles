# Plymouth splash for a rice theme (D-044), built from the theme's
# `integration.boot` data and colour tokens at rebuild time:
#   sigil        single-colour SVG, recoloured to accent.primary
#   promptLabel  copy shown above the real passphrase/question prompt
#   font         optional TTF for prompt text (boot.plymouth.font)
#   bullets      optional { font; glyphs; } (D-102): each typed character
#                shows one of the glyphs instead of a dot, the newest in
#                accent.primary and the rest in fg.primary
# Fog, the full ink ring (D-077), and the bullet glyph are generated
# here, so a theme only supplies the sigil. Output follows the Plymouth
# theme layout: share/plymouth/themes/<name>/.
{ pkgs, lib }:
{ themeName, theme }:
let
  name = "rice-${themeName}";
  boot = theme.integration.boot;
  colors = theme.tokens.colors;

  channels = hex: map (offset: lib.fromHexString (builtins.substring offset 2 hex)) [ 1 3 5 ];
  # "#rrggbb" → "r, g, b" with 0–1 floats, the form Plymouth script takes.
  unit = c: let m = (c * 1000 + 127) / 255; in "${toString (m / 1000)}.${lib.fixedWidthString 3 "0" (toString (lib.mod m 1000))}";
  rgb = hex: lib.concatMapStringsSep ", " unit (channels hex);
  # Plymouth script string literal.
  scriptString = s: lib.replaceStrings [ "\\" "\"" "\n" ] [ "\\\\" "\\\"" " " ] s;

  accent = colors.accent.primary;
  bullets = boot.bullets or null;

  # Each glyph twice (ash and flame), cropped to the band from the
  # baseline up to the font's ascent, so the script can line them up on
  # one baseline at any scale.
  renderBullets = pkgs.writeText "render-bullets.py" ''
    import sys
    from PIL import Image, ImageDraw, ImageFont

    import os
    # The build runs in the C locale: decode the glyphs as UTF-8 by hand.
    font_path, out = sys.argv[1], sys.argv[3]
    glyphs = os.fsencode(sys.argv[2]).decode("utf-8")
    tints = {"ash": sys.argv[4], "flame": sys.argv[5]}
    size = 160
    font = ImageFont.truetype(font_path, size)
    ascent, descent = font.getmetrics()
    pad = 8
    for i, ch in enumerate(glyphs):
        left, _, right, _ = font.getbbox(ch, anchor="ls")
        w, h = right - left + pad * 2, ascent + pad * 2
        for name, tint in tints.items():
            img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
            ImageDraw.Draw(img).text((pad - left, pad + ascent), ch, font=font, fill=tint, anchor="ls")
            img.save(f"{out}/rune-{name}-{i}.png")
    print(len(glyphs))
  '';

  script = pkgs.replaceVars ./_plymouth-theme.script {
    bgTop = rgb colors.bg.sunken;
    bgBottom = rgb colors.bg.base;
    labelColor = rgb accent;
    textColor = rgb colors.fg.primary;
    mutedColor = rgb colors.fg.muted;
    promptLabel = scriptString (boot.promptLabel or "");
    font = scriptString (theme.tokens.typography.families.display or "Sans");
    # Filled in by the build, which counts the glyphs it renders (Nix
    # strings are bytes, so it can't count characters).
    bulletCount = "__BULLET_COUNT__";
  };

  # Ink ring, full: a soft, wider pass that reads as ink soaking into
  # paper under a crisp circle. No displacement: noise pushed the stroke
  # off-centre and lumpy around the sigil.
  ringSvg = pkgs.writeText "ring.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" width="400" height="400" viewBox="0 0 400 400">
      <defs>
        <filter id="bleed" x="-15%" y="-15%" width="130%" height="130%">
          <feGaussianBlur stdDeviation="4"/>
        </filter>
      </defs>
      <g fill="none" stroke="${accent}">
        <circle cx="200" cy="200" r="168" stroke-width="12" stroke-opacity="0.3" filter="url(#bleed)"/>
        <circle cx="200" cy="200" r="168" stroke-width="4.5"/>
      </g>
    </svg>
  '';
in
pkgs.runCommand "plymouth-theme-${name}"
{
  nativeBuildInputs = [ pkgs.resvg pkgs.imagemagick ]
    ++ lib.optional (bullets != null) (pkgs.python3.withPackages (ps: [ ps.pillow ]));
  passthru = { inherit name; };
} ''
  dir="$out/share/plymouth/themes/${name}"
  mkdir -p "$dir"

  # Sigil and glow on one padded canvas so the script scales them together.
  resvg --width 512 ${boot.sigil} sigil-raw.png
  magick sigil-raw.png -fill '${accent}' -colorize 100 \
    -background none -gravity center -extent 640x640 "$dir/sigil.png"
  # Blur only the alpha, then repaint: transparent pixels are black and
  # would otherwise bleed into a dark halo.
  magick "$dir/sigil.png" -channel A -blur 0x18 -evaluate multiply 0.9 +channel \
    -fill '${accent}' -colorize 100 "$dir/glow.png"

  # Fog: blurred fractal noise as the alpha of a fog-tinted layer, faded
  # out toward the top so the bank hugs the floor.
  magick -seed 7 -size 480x264 plasma:fractal -blur 0x14 -colorspace Gray -level 35%,95% noise.png
  magick -size 480x264 gradient:black-white -evaluate pow 0.6 floor.png
  magick noise.png floor.png -compose Multiply -composite alpha.png
  magick -size 480x264 'xc:${colors.accent.secondary}' alpha.png \
    -alpha off -compose CopyOpacity -composite "$dir/fog.png"

  magick -size 32x32 xc:none -fill '${accent}' -draw 'polygon 16,2 30,16 16,30 2,16' "$dir/bullet.png"

  resvg ${ringSvg} "$dir/ring.png"
  bullets=0
  ${lib.optionalString (bullets != null) ''
    bullets="$(python3 ${renderBullets} ${bullets.font} ${lib.escapeShellArg bullets.glyphs} "$dir" '${colors.fg.primary}' '${accent}')"
  ''}

  sed "s/__BULLET_COUNT__/$bullets/" ${script} > "$dir/${name}.script"
  cat > "$dir/${name}.plymouth" <<EOF
  [Plymouth Theme]
  Name=${name}
  Description=Rice boot splash for ${theme.meta.displayName or themeName}
  ModuleName=script

  [script]
  ImageDir=$dir
  ScriptFile=$dir/${name}.script
  EOF
''
