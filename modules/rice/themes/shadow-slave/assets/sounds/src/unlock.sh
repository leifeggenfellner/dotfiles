#!/usr/bin/env bash
# shellcheck disable=SC2154 source=/dev/null  # $tmp comes from lib.sh
# unlock: the white flame lit, a short rising glassy figure.
. "$(dirname "$0")/lib.sh"
# The second note starts as the first fades, mixed rather than spliced,
# so there is no click at the seam.
gen "$tmp/b.wav" synth 0.7 sine 1318.5 fade h 0.04 0.7 0.6 vol 0.45 pad 0.1 0
gen "$tmp/a-long.wav" synth 0.16 sine 880 fade p 0.003 0.16 0.12 vol 0.4 pad 0 0.66
sox -m "$tmp/a-long.wav" "$tmp/b.wav" "$tmp/seq.wav" reverb 35
finish unlock.wav -2 "$tmp/seq.wav"
