#!/usr/bin/env bash
# Renders the live-wallpaper plates (#100, D-096) from their sources:
# Real-ESRGAN x4plus, then a 16:10 crop, then a 2560x1600 JPEG one level
# up. The upscaler needs a Vulkan GPU, so the outputs are committed, like
# the sound recipes' renders.
# Usage: nix shell nixpkgs#realesrgan-ncnn-vulkan nixpkgs#imagemagick -c ./render.sh
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# name  crop at 4x (WxH+X+Y)
#   hall:   1000x563 source; the 16:10 window puts the Fool's seat
#           on the screen's centre and ends just before the vertical
#           watermark at the bottom right (source x ~962), so it drops
#           about seven source rows at the top and bottom.
plates=(
    "hall 3504x2190+335+31"
)

for entry in "${plates[@]}"; do
    read -r name crop <<<"$entry"
    # Small tiles keep each GPU submit short; a lost device still exits 0
    # and leaves black tiles, so its log is the failure signal.
    if ! realesrgan-ncnn-vulkan -i "$name.src.png" -o "$tmp/$name.png" \
        -n realesrgan-x4plus -t 128 2>"$tmp/$name.log" \
        || grep -qi 'failed' "$tmp/$name.log"; then
        cat "$tmp/$name.log" >&2
        echo "render.sh: upscaling $name failed" >&2
        exit 1
    fi
    magick "$tmp/$name.png" -crop "$crop" +repage \
        -resize 2560x1600 -strip -sampling-factor 4:2:0 -quality 90 \
        "../$name.jpg"
    echo "rendered ../$name.jpg"
done
