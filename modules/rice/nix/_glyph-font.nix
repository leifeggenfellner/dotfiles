# Glyph font builder for `integration.fonts.glyphs` (D-099). A theme
# ships a directory of single-glyph SVGs; this turns them into an OTF
# whose glyphs sit in the Private Use Area, one per file in file-name
# order: the first file is U+E000, the next U+E001, and so on.
#
# Each SVG's viewBox is the glyph cell: its height spans the em (1000
# units), its width is the advance, and its bottom sits 100 units under
# the baseline. Strokes are expanded to outlines by FontForge with the
# SVG's own width, caps and joins, so the SVGs stay the source of truth
# (commit strokes, never outlines). The build fails unless every file
# became a code point.
{ pkgs, lib }:
let
  script = pkgs.writeText "rice-glyph-font.py" ''
    import os, re, sys, tempfile
    import xml.etree.ElementTree as ET
    import fontforge

    ET.register_namespace("", "http://www.w3.org/2000/svg")

    family, out, files = sys.argv[1], sys.argv[2], sys.argv[3:]
    font = fontforge.font()
    font.familyname = font.fullname = family
    font.fontname = re.sub(r"[^A-Za-z0-9]", "", family)
    font.version = "1.0"
    font.encoding = "UnicodeFull"
    font.em = 1000
    font.ascent, font.descent = 900, 100
    for attr in ("os2_winascent", "os2_typoascent", "hhea_ascent"):
        setattr(font, attr, 900)
    font.os2_windescent = 100
    font.os2_typodescent = font.hhea_descent = -100
    font.os2_typolinegap = font.hhea_linegap = 0
    font.os2_winascent_add = font.os2_windescent_add = False
    font.os2_typoascent_add = font.os2_typodescent_add = False
    font.hhea_ascent_add = font.hhea_descent_add = False
    scratch = font.createChar(-1, "scratch")

    for i, path in enumerate(files):
        tree = ET.parse(path)
        svg = tree.getroot()
        vb = svg.get("viewBox")
        if not vb:
            sys.exit(f"{path}: no viewBox")
        minx, miny, w, h = (float(v) for v in vb.replace(",", " ").split())
        k = 1000 / h
        g = font.createChar(0xE000 + i, os.path.splitext(os.path.basename(path))[0])
        # Every shape is ink: import each on its own so its winding is
        # right in isolation (a stroked loop keeps its counter, a disc on
        # a stroke stays a disc), then merge them all.
        shapes = list(svg)
        layer = fontforge.layer()
        for shape in shapes:
            for other in list(svg):
                svg.remove(other)
            svg.append(shape)
            with tempfile.NamedTemporaryFile("wb", suffix=".svg", delete=False) as tmp:
                tree.write(tmp)
            scratch.clear()
            scratch.importOutlines(tmp.name)
            os.unlink(tmp.name)
            scratch.correctDirection()
            layer += scratch.foreground
        g.foreground = layer
        g.removeOverlap()
        # FontForge scales the viewBox height to the em and puts user y=0
        # on the ascent; move the viewBox origin to the cell's top left.
        g.transform((1, 0, 0, 1, -minx * k, miny * k))
        g.width = round(w * k)
        g.round()

    font.removeGlyph(scratch)
    font.generate(out)
  '';
in
{ family, dir }:
let
  files = lib.sort lib.lessThan
    (lib.filter (lib.hasSuffix ".svg") (lib.attrNames (builtins.readDir dir)));
  fileName = lib.replaceStrings [ " " ] [ "" ] family;
in
pkgs.runCommand "rice-font-${lib.toLower fileName}"
{
  nativeBuildInputs = [ pkgs.fontforge pkgs.fontconfig ];
  src = dir;
}
  ''
    otf=$out/share/fonts/opentype/${fileName}.otf
    mkdir -p "$(dirname "$otf")"
    fontforge -lang=py -script ${script} ${lib.escapeShellArg family} "$otf" \
      ${lib.concatMapStringsSep " " (f: "\"$src\"/${lib.escapeShellArg f}") files}

    # Every glyph must have landed on its code point.
    family="$(fc-query --format '%{family}' "$otf")"
    [ "$family" = ${lib.escapeShellArg family} ] \
      || { echo "glyph font: family is '$family'" >&2; exit 1; }
    charset="$(fc-query --format '%{charset}' "$otf")"
    for i in $(seq 0 ${toString (lib.length files - 1)}); do
      cp=$((0xE000 + i)) found=0
      for r in $charset; do
        lo=$((16#''${r%-*})) hi=$((16#''${r#*-}))
        if [ "$lo" -le "$cp" ] && [ "$cp" -le "$hi" ]; then found=1; fi
      done
      [ "$found" = 1 ] || { printf 'glyph font: U+%04X is missing\n' "$cp" >&2; exit 1; }
    done
  ''
