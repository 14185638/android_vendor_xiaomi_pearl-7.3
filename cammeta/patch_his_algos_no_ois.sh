#!/usr/bin/env bash
# Clear oisEnabled in the Aristotle 13T libHISCppAlgos.so wide/main lens configs
# (M9/M12A/M12GL/M12CN/N16U) and Conf default so EIS runs without bogus OIS compensation.
# PEARL has no OIS hardware. Aligned with xaga-vndk202504 commit 67cb325.
set -eu

so="${1:?usage: patch_his_algos_no_ois.sh <libHISCppAlgos.so>}"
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

patch4 $((0x161c94)) 68420939 7f420939
patch4 $((0x162c78)) 68420939 7f420939
patch4 $((0x163c78)) 68420939 7f420939
patch4 $((0x165190)) 68420939 7f420939
patch4 $((0x1663d8)) 68420939 7f420939
patch4 $((0x1ce44c)) 69220f39 7f220f39
