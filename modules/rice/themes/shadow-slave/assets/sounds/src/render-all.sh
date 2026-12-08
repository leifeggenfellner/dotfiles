#!/usr/bin/env bash
# Renders every Sunless cue from its recipe here.
# Usage: nix shell nixpkgs#sox -c ./render-all.sh
set -euo pipefail
cd "$(dirname "$0")"
for recipe in *.sh; do
    if [ "$recipe" != lib.sh ] && [ "$recipe" != render-all.sh ]; then
        bash "$recipe"
    fi
done
