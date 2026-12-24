#!/usr/bin/env bash
# Install Ghidra 12.1.3 and prepare a private WORKING COPY of the saved IC2 project (cloud/Linux).
#
#   bash scripts/fetch-original-inputs.sh --decompile --ghidra ~/ic2-original   # first
#   bash scripts/setup-ghidra.sh [INPUTS] [WORK]    # defaults: ~/ic2-original ~/ic2-ghidra
#
# Needs Java 21+, curl and unzip. Ghidra goes to ${IC2_TOOLS:-~/tools}. 12.1.3 is the version that made the
# project and the pinned text dump: a newer one may upgrade the project database and decompile differently.
# The fetched project is never opened; only the copy in WORK is. An existing WORK/project is kept as it is.
set -euo pipefail
umask 077
name=ghidra_12.1.3_PUBLIC
url=https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_12.1.3_build/${name}_20260817.zip
sha=93a5d11a9ad510622acaaf908c556a7b9b764d338e78a7567f3689bf5081fd54
inputs=$(realpath -m -- "${1:-$HOME/ic2-original}")
work=$(realpath -m -- "${2:-$HOME/ic2-ghidra}")
tools=$(realpath -m -- "${IC2_TOOLS:-$HOME/tools}")

die() { echo "setup-ghidra: $*" >&2; exit 1; }
[ -d "$inputs/ghidra_projects/IC2.rep" ] || die "no Ghidra project in $inputs; run fetch-original-inputs.sh --ghidra"
probe=$work
while [ ! -d "$probe" ]; do probe=$(dirname -- "$probe"); done
if git -C "$probe" rev-parse --git-dir >/dev/null 2>&1; then die "WORK is inside a Git repository"; fi

if [ ! -x "$tools/$name/support/analyzeHeadless" ]; then
  mkdir -p -- "$tools"
  tmp=$(mktemp -d -- "$tools/.ghidra.XXXXXX")
  trap 'rm -rf -- "$tmp"' EXIT
  curl -fsSL --retry 2 -o "$tmp/ghidra.zip" "$url"
  echo "$sha  $tmp/ghidra.zip" | sha256sum -c --quiet - || die "Ghidra download does not match its pin"
  unzip -q "$tmp/ghidra.zip" -d "$tmp"
  mv -n -- "$tmp/$name" "$tools/$name"
fi

mkdir -p -- "$work/out"
if [ ! -e "$work/project" ]; then
  cp -a -- "$inputs/ghidra_projects" "$work/project"
  # Ghidra only lets the recorded owner open a project; make the copy ours.
  sed -i "s/\(NAME=\"OWNER\" TYPE=\"string\" VALUE=\)\"[^\"]*\"/\1\"$(id -un)\"/" "$work/project/IC2.rep/project.prp"
fi
echo "Ghidra:       $tools/$name"
echo "Working copy: $work/project (project IC2)"
