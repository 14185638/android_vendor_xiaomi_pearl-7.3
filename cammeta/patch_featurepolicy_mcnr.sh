#!/usr/bin/env bash
# NOP `b.ne 0x84788` (e1000054 -> 1f2003d5) in evaluateP1DMASetting_Streaming so only
# the master sensor sets global mcnrConfig; prevents the 2MP macro sensor (dsNum=2) from
# overwriting 4K video dsNum=4. Matches xaga_port_aristotle on the identical 13T binary.
set -eu

so="${1:?usage: patch_featurepolicy_mcnr.sh <libmtkcam_hal_core_featurepolicy.so>}"
[ -f "$so" ] || { echo "not a file: $so" >&2; exit 1; }

offset=$((0x8476c))
cur="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$cur" = "1f2003d5" ]; then
  echo "already patched: $so"
  exit 0
fi
if [ "$cur" != "e1000054" ]; then
  echo "unexpected instruction bytes at 0x8476c: $cur (expected e1000054)" >&2
  exit 1
fi

printf '\x1f\x20\x03\xd5' | dd of="$so" bs=1 seek="$offset" count=4 conv=notrunc status=none
new="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$new" != "1f2003d5" ]; then
  echo "failed to patch $so (got $new)" >&2
  exit 1
fi
echo "patched evaluateP1DMASetting_Streaming master-only mcnrConfig at 0x8476c"
