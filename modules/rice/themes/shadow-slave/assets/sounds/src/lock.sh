#!/usr/bin/env bash
# shellcheck disable=SC2154 source=/dev/null  # $tmp comes from lib.sh
# lock: sinking into the Soul Sea, a low swell falling away under dark
# water.
. "$(dirname "$0")/lib.sh"
gen "$tmp/swell.wav" synth 0.9 sine 98-55 fade h 0.15 0.9 0.6 vol 0.6
gen "$tmp/water.wav" synth 0.9 brownnoise sinc 60-500 fade h 0.2 0.9 0.6 vol 0.25
sox -m "$tmp/swell.wav" "$tmp/water.wav" "$tmp/mix.wav" reverb 50
finish lock.wav -2 "$tmp/mix.wav"
