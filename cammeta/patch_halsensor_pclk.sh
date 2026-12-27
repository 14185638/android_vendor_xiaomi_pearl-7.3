#!/usr/bin/env bash
# Fix libcam.halsensor.so G_PCLK_BY_SCENARIO ioctl size mismatch (0xc0084dc2 -> 0xc0104dc2).
# The OS3.0.3 pearl libcam.halsensor.so allocates a 16-byte struct at sp+8 and reads pclk
# from offset +8 (sp+16), while passing the legacy 8-byte cmd 0xc0084dc2. Switching 0x3ee84
# from `movk w1, #0xc008, lsl #16` (0x72b80101) to `movk w1, #0xc010, lsl #16` (0x72b80201)
# routes the call to the kernel's 16-byte g_pclk_by_scenario_13t handler.
set -eu

so="${1:?usage: patch_halsensor_pclk.sh <libcam.halsensor.so>}"
[ -f "$so" ] || { echo "not a file: $so" >&2; exit 1; }

offset=$((0x3ee84))
cur="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$cur" = "0102b872" ]; then
  echo "already patched: $so"
  exit 0
fi
if [ "$cur" != "0101b872" ]; then
  echo "unexpected instruction bytes at 0x3ee84: $cur (expected 0101b872)" >&2
  exit 1
fi

printf '\x01\x02\xb8\x72' | dd of="$so" bs=1 seek="$offset" count=4 conv=notrunc status=none
new="$(od -An -tx1 -j "$offset" -N 4 "$so" | tr -d ' \n')"
if [ "$new" != "0102b872" ]; then
  echo "failed to patch $so (got $new)" >&2
  exit 1
fi
echo "patched G_PCLK_BY_SCENARIO cmd at 0x3ee84: 0xc0084dc2 -> 0xc0104dc2"
