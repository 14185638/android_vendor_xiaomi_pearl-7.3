#!/usr/bin/env bash
# Widen ARISTOTLE_BACK_WIDE availableHfpsMaxResolutions from 1920x1080@60 to
# 3840x2160@60.  The 13T libcam.halsensor.so hardcodes 1920/1080 in
# constructCustStaticMetadata_PLATFORM_SENSOR_SENSOR_DRVNAME_ARISTOTLE_BACK_WIDE.
# Idempotent byte patch; run after patch_halsensor_pclk.sh.
set -eu

so="${1:?usage: patch_halsensor_hfps.sh <libcam.halsensor.so>}"
[ -f "$so" ] || { echo "not a file: $so" >&2; exit 1; }

patch4() {
  local off="$1" expect="$2" repl="$3" cur new
  cur="$(od -An -tx1 -j "$off" -N 4 "$so" | tr -d ' \n')"
  if [ "$cur" = "$repl" ]; then
    echo "already patched at $(printf '0x%x' "$off"): $so"
    return 0
  fi
  if [ "$cur" != "$expect" ]; then
    echo "unexpected bytes at $(printf '0x%x' "$off"): $cur (expected $expect)" >&2
    exit 1
  fi
  printf "\\x${repl:0:2}\\x${repl:2:2}\\x${repl:4:2}\\x${repl:6:2}" | dd of="$so" bs=1 seek="$off" count=4 conv=notrunc status=none
  new="$(od -An -tx1 -j "$off" -N 4 "$so" | tr -d ' \n')"
  [ "$new" = "$repl" ] || { echo "failed to patch $(printf '0x%x' "$off") (got $new)" >&2; exit 1; }
  echo "patched $(printf '0x%x' "$off"): $expect -> $repl"
}

# 1920 -> 3840 (mov w23, #0x780 -> mov w23, #0xf00)
patch4 $((0xe16c8)) 17f08052 17e08152
# 1080 -> 2160 (mov w24, #0x438 -> mov w24, #0x870)
patch4 $((0xe16dc)) 18878052 180e8152
