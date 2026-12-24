#!/usr/bin/env bash
# Fetch the private original-game inputs from the owner's Drive, read-only, and verify them.
#
#   bash scripts/fetch-original-inputs.sh [--decompile] [--ghidra] [DEST]
#
# DEST defaults to ~/ic2-original and must be outside every Git working tree.
# Always: the original EXE, DAT, HLP. --decompile: the pinned text extracts (into DEST/decompile).
# --ghidra: the existing Ghidra project (into DEST/ghidra_projects).
# Files already present with the right hash are kept; a wrong one stops the script and is never overwritten.
# Source folder: $IC2_DRIVE_ASSETS (default gdrive:IC2/original). Only `rclone copyto`/`copy` from Drive are used;
# rclone's configuration is never printed. Exit: 0 verified, 1 fetch or verification failure, 2 usage or setup.
set -euo pipefail
umask 077

assets=${IC2_DRIVE_ASSETS:-gdrive:IC2/original}
decomp=${IC2_DECOMPILE_DRIVE:-gdrive:IC2/decompilation}
want_decompile=0 want_ghidra=0 dest=

die() { echo "fetch-original-inputs: $2" >&2; exit "$1"; }

while [ $# -gt 0 ]; do
  case $1 in
    --decompile) want_decompile=1 ;;
    --ghidra) want_ghidra=1 ;;
    -h|--help) sed -n '2,12s/^# \{0,1\}//p' "$0"; exit 0 ;;
    -*) die 2 "unknown option $1" ;;
    *) [ -z "$dest" ] || die 2 "more than one DEST"; dest=$1 ;;
  esac
  shift
done
dest=$(realpath -m -- "${dest:-$HOME/ic2-original}")

command -v rclone >/dev/null || die 2 "rclone is not installed"

# Refuse a destination inside a Git working tree, before creating anything there.
probe=$dest
while [ ! -d "$probe" ]; do probe=$(dirname -- "$probe"); done
if git -C "$probe" rev-parse --git-dir >/dev/null 2>&1; then
  die 2 "DEST is inside a Git repository; choose a private directory outside it"
fi
mkdir -p -- "$dest"

# name|bytes|sha256. The Drive folder also holds patched builds ("fast", "watch", "rollingsave");
# "fast" has the SAME SIZE as the original, so only the hash tells them apart.
pins=(
  "Imperial Conquest 2.exe|1166336|9d753d5de78801f2368d06125cc87f296b92f671b686c39fd6ac149838ebba31"
  "Imperial Conquest 2.dat|140706|94d0ccfc67148d727de4c4e60aefc3c53ba9e67775bd689f0fcb2e23c12e5fbd"
  "Imperial Conquest 2.hlp|52661|f240739d5e0073106b65254446dd887da50e7677d1788d7e5065461149d4249d"
)
decompile_pins=(
  "all_app_functions.txt|1566392|2018c205a4e4ea4a4079f2d166623fb571062832d76e19b72e11d1f0edac87d8"
  "delphi_symbols.tsv|9959|c4dbf9bb6a1b4f2907bb9f9ef904d60150997a4f86d08e0dd3195ba87365f58f"
  "news_log_decomp.txt|7720|274d60b2af6ed30dbc11ce59a189d86ce70b15b6f94112efbe2cfba6309622dd"
)

verify() {  # FILE BYTES SHA256
  [ "$(stat -c %s -- "$1")" = "$2" ] && [ "$(sha256sum < "$1" | cut -d' ' -f1)" = "$3" ]
}

fetch_one() {  # NAME BYTES SHA256: download beside the target, verify, then move into place
  local out="$dest/$1" tmp
  if [ -e "$out" ]; then
    verify "$out" "$2" "$3" && { echo "ok (present)  $1"; return 0; }
    echo "MISMATCH (existing file left untouched)  $1" >&2; return 1
  fi
  tmp=$(mktemp -d -- "$dest/.partial.XXXXXX") || return 1
  if ! rclone copyto --log-level ERROR "$assets/$1" "$tmp/file"; then
    rm -rf -- "$tmp"; echo "DOWNLOAD FAILED  $1" >&2; return 1
  fi
  if ! verify "$tmp/file" "$2" "$3"; then
    rm -rf -- "$tmp"; echo "MISMATCH (download discarded)  $1" >&2; return 1
  fi
  mv -n -- "$tmp/file" "$out" && rm -rf -- "$tmp" && echo "ok (fetched)  $1"
}

pids=()
for p in "${pins[@]}"; do
  IFS='|' read -r n b h <<<"$p"
  fetch_one "$n" "$b" "$h" & pids+=($!)
done
if [ $want_decompile = 1 ]; then
  rclone copy --log-level ERROR --immutable --transfers 8 --exclude '/ghidra_projects/**' \
    "$decomp" "$dest/decompile" & pids+=($!)
fi
if [ $want_ghidra = 1 ]; then
  rclone copy --log-level ERROR --immutable --transfers 8 \
    "$decomp/ghidra_projects" "$dest/ghidra_projects" & pids+=($!)
fi
rc=0
for pid in "${pids[@]}"; do wait "$pid" || rc=1; done

if [ $want_decompile = 1 ]; then
  for p in "${decompile_pins[@]}"; do
    IFS='|' read -r n b h <<<"$p"
    if [ -f "$dest/decompile/$n" ] && verify "$dest/decompile/$n" "$b" "$h"; then echo "ok            decompile/$n"
    else echo "MISSING OR MISMATCH  decompile/$n" >&2; rc=1; fi
  done
fi
[ $rc = 0 ] || die 1 "not all inputs were verified; do not use this directory"
echo "Verified inputs in: $dest"
