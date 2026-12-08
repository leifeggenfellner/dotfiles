#!/usr/bin/env bash
# shellcheck disable=SC2154 source=/dev/null  # $tmp comes from lib.sh
# shadow-step: a soft dark swish, a shadow moving; far under the other
# cues because it fires on every workspace change.
. "$(dirname "$0")/lib.sh"
gen "$tmp/swish.wav" synth 0.26 brownnoise sinc 120-900 fade h 0.07 0.26 0.17 vol 0.5
finish shadow-step.wav -12 "$tmp/swish.wav"
