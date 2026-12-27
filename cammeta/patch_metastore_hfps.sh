#!/usr/bin/env bash
# Widen 13T libmtkcam_metastore.so HFPS resolution metadata for
# ARISTOTLE_BACK_SAT and ARISTOTLE_BACK_3PARTSAT from 1920x1080@60 to
# 3840x2160@60.  Idempotent byte patch on the raw prebuilt.
set -eu

so="${1:?usage: patch_metastore_hfps.sh <libmtkcam_metastore.so>}"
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

# ARISTOTLE_BACK_SAT
patch4 $((0x5e7d8)) 17f08052 17e08152
patch4 $((0x5e7ec)) 18878052 180e8152
# ARISTOTLE_BACK_3PARTSAT
patch4 $((0x4bd08)) 17f08052 17e08152
patch4 $((0x4bd1c)) 18878052 180e8152
