# Boot

- `sefirah_castle.svg`: the boot splash sigil (D-044), Sefirah Castle's
  emblem above the gray fog. The splash uses it as a single-colour mask
  and recolours it to the gold. Traced from `src/sefirah_castle.png`;
  the medallion's outer border is dropped because the splash draws its
  own ring.

Retrace after changing the source:

```sh
magick src/sefirah_castle.png -colorspace gray -resize 300% \
  -statistic median 11x11 -threshold 40% \
  -morphology Open Disk:3 -morphology Close Disk:2 -negate pbm:- \
  | potrace -s --turdsize 400 --alphamax 1.1 --opttolerance 0.4 \
      -o sefirah_castle.svg -
```

Credit: the emblem is artwork of *Lord of the Mysteries*, supplied by
the user, artist unknown. It is used for personal, non-commercial
desktop theming only (see `../wallpapers/CREDITS.md`).
