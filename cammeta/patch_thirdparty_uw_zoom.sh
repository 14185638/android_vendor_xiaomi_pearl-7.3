#!/usr/bin/env bash
# NOP the branch at 0x7f38c in MiSensorControlDecision::doDecision (60070035 -> 1f2003d5)
# so ultra-wide at logical zoom <= 1x follows the FOV-matched zoom from ZoomTranslator
# instead of resetting to full-frame (~0.7x) for non-CTS clients.
# Aligned with xaga-vndk202504 commit 7c7c749 on the identical 13T binary.
set -eu

so="${1:?usage: patch_thirdparty_uw_zoom.sh <libmtkcam_thirdparty.customer.so>}"
[ -f "$so" ] || { echo "not a file: $so" >&2; exit 1; }

offset=$((0x7f38c))
cur="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$cur" = "1f2003d5" ]; then
  echo "already patched: $so"
  exit 0
fi
if [ "$cur" != "60070035" ]; then
  echo "unexpected instruction bytes at 0x7f38c: $cur (expected 60070035)" >&2
  exit 1
fi

printf '\x1f\x20\x03\xd5' | dd of="$so" bs=1 seek="$offset" count=4 conv=notrunc status=none
new="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$new" != "1f2003d5" ]; then
  echo "failed to patch $so (got $new)" >&2
  exit 1
fi
echo "patched MiSensorControlDecision::doDecision UW <1x zoom at 0x7f38c"
