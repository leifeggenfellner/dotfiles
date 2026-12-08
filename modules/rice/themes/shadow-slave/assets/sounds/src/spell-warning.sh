#!/usr/bin/env bash
# shellcheck disable=SC2154 source=/dev/null  # $tmp comes from lib.sh
# spell-warning: a critical notice, two low tones a minor second apart
# beating against each other, cut short.
. "$(dirname "$0")/lib.sh"
gen "$tmp/a.wav" synth 0.9 sine 220 fade p 0.006 0.9 0.6 vol 0.5
gen "$tmp/b.wav" synth 0.9 sine 233.1 fade p 0.006 0.9 0.6 vol 0.45
gen "$tmp/c.wav" synth 0.9 sine 659.3 fade p 0.003 0.4 0.38 vol 0.15
sox -m "$tmp/a.wav" "$tmp/b.wav" "$tmp/c.wav" "$tmp/mix.wav" reverb 30
finish spell-warning.wav 0 "$tmp/mix.wav"
