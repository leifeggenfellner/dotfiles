# Boot (D-102)

- `black_sun.svg`: the boot splash sigil. A mask: the splash recolours
  every shape to `accent.primary` and keeps the alpha, so the sun is the
  dark hole in its corona. The seven cores orbit at 2.4x the sun's
  radius, as in `soul-sea.frag`.
- `CormorantGaramond-MediumItalic.ttf`: the splash's prompt font, the
  only font in the initrd. A static weight-500 instance of Cormorant
  Garamond Italic, subset to Latin-1 and typographic quotes.
- `NotoSansRunic-Futhark.ttf`: Noto Sans Runic cut down to the 24 Elder
  Futhark letters, rendered to the rune bullets at build.

Both fonts are under the SIL Open Font License 1.1
(<https://openfontlicense.org>): Cormorant Garamond by Christian
Thalmann, Noto Sans Runic by Google. Remade from nixpkgs' `google-fonts`
with fontTools:

```sh
fonttools varLib.instancer 'CormorantGaramond-Italic[wght].ttf' wght=500 \
  --update-name-table -o cg.ttf
pyftsubset cg.ttf --unicodes='U+0020-007E,U+00A0-00FF,U+2013-2014,U+2018-201D,U+2026' \
  --layout-features='kern,liga' --output-file=CormorantGaramond-MediumItalic.ttf
# Name it plain "Cormorant Garamond", the family the splash asks for.
python3 -c 'from fontTools.ttLib import TTFont
f = TTFont("CormorantGaramond-MediumItalic.ttf"); n = f["name"]
for i in (16, 17, 21, 22): n.removeNames(nameID=i)
for i, v in ((1, "Cormorant Garamond"), (2, "Italic"), (16, "Cormorant Garamond"), (17, "Medium Italic")):
    n.setName(v, i, 3, 1, 0x409)
f.save("CormorantGaramond-MediumItalic.ttf")'
pyftsubset NotoSansRunic-Regular.ttf \
  --unicodes='U+16A0,U+16A2,U+16A6,U+16A8,U+16B1,U+16B2,U+16B7,U+16B9,U+16BA,U+16BE,U+16C1,U+16C3,U+16C7,U+16C8,U+16C9,U+16CA,U+16CF,U+16D2,U+16D6,U+16D7,U+16DA,U+16DC,U+16DE,U+16DF' \
  --output-file=NotoSansRunic-Futhark.ttf
```
