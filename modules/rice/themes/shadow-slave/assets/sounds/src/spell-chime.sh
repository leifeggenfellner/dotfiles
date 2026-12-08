#!/usr/bin/env bash
# shellcheck disable=SC2154 source=/dev/null  # $tmp comes from lib.sh
# spell-chime: the Spell's voice, a cold glassy chime (two partials a
# fifth and an octave apart) with a long, thin tail.
. "$(dirname "$0")/lib.sh"
gen "$tmp/a.wav" synth 1.6 sine 1318.5 fade p 0.004 1.6 1.5 vol 0.5
gen "$tmp/b.wav" synth 1.6 sine 1975.5 fade p 0.004 1.2 1.15 vol 0.25
gen "$tmp/c.wav" synth 1.6 sine 2637 fade p 0.002 0.5 0.48 vol 0.12
sox -m "$tmp/a.wav" "$tmp/b.wav" "$tmp/c.wav" "$tmp/mix.wav" reverb 40 50 60
finish spell-chime.wav -2 "$tmp/mix.wav"
