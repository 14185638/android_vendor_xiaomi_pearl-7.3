#!/usr/bin/env bash
# Cap SatSensorControl::mCameraNum to 2 (Ultra 0.6x + Wide 1x..20x), excluding the 2MP
# fixed-focus macro sensor (pearlgc02m1) from SAT. Matches xaga_port_aristotle on the
# identical 13T libmtkcam_thirdparty.customer.so binary.
set -eu

so="${1:?usage: patch_sat_mcameranum.sh <libmtkcam_thirdparty.customer.so>}"
[ -f "$so" ] || { echo "not a file: $so" >&2; exit 1; }

offset=$((0x14bcfc))
cur="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$cur" = "48008052" ]; then
  echo "already patched: $so"
  exit 0
fi
if [ "$cur" != "08fd42d3" ]; then
  echo "unexpected instruction bytes at 0x14bcfc: $cur (expected 08fd42d3)" >&2
  exit 1
fi

printf '\x48\x00\x80\x52' | dd of="$so" bs=1 seek="$offset" count=4 conv=notrunc status=none
new="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$new" != "48008052" ]; then
  echo "failed to patch $so (got $new)" >&2
  exit 1
fi
echo "patched SatSensorControl::init mCameraNum=2 at 0x14bcfc"
