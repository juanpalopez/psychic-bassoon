#!/usr/bin/env bash
# Puts the sounds of the private sound repo into the Godot project, before it is imported and
# exported. Their licence allows them inside the game but not as loose files, so they never go
# into this public repo: godot/private_sounds/ is in .gitignore.
#
#   scripts/add-private-sounds.sh               # fetch the commit in .sounds-version with your
#                                               # own git access; without access, warn and go on
#   scripts/add-private-sounds.sh <checkout>    # copy from a checkout of the repo (the release
#                                               # workflow); anything missing is an error
#
# Without the sounds the game still builds and plays the ones in godot/assets/audio.
#   PKD_SOUNDS_URL   the sound repo (default: beside this repo, by its origin's address)
set -euo pipefail

cd "$(dirname "$0")/.."
# git must never act on the game repo for the sound repo: a clone with a damaged .git makes it
# look in the folder above, and a git hook names the game repo in the environment
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
GIT_CEILING_DIRECTORIES="$(pwd -P)"
export GIT_CEILING_DIRECTORIES
TARGET="godot/private_sounds"
CLONE=".private-sounds"
REPO="kingdom-of-the-fold-audio"
ref="$(tr -d '[:space:]' < .sounds-version)"
[[ "$ref" =~ ^[0-9a-f]{40}$ ]] || { echo "::error::.sounds-version is not a full commit id." >&2; exit 1; }

# start clean, so a sound that was taken out of the repo does not stay in a build
rm -rf "$TARGET"

if [ $# -gt 0 ]; then
  source_dir="$1"
else
  source_dir="$CLONE"
  url="${PKD_SOUNDS_URL:-}"
  if [ -z "$url" ]; then
    origin="$(git remote get-url origin 2>/dev/null || true)"
    # the same owner, protocol and sign-in as this clone
    if [[ "$origin" == */* ]]; then url="${origin%/*}/${REPO}.git"; fi
  fi
  export GIT_TERMINAL_PROMPT=0
  export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-ssh -o BatchMode=yes}"
  git init -q "$CLONE" # also repairs a damaged one
  if ! git -C "$CLONE" cat-file -e "${ref}^{commit}" 2>/dev/null \
    && ! git -C "$CLONE" fetch -q --depth 1 "${url:-none}" "$ref"; then
    echo "::warning::Could not fetch the private sounds (see the lines above): this build plays only the public ones." >&2
    exit 0
  fi
  git -C "$CLONE" -c advice.detachedHead=false checkout -q -f "$ref"
  # only what the pinned commit holds: no stray file (iCloud's "name 2" copies) gets in
  git -C "$CLONE" clean -fdxq
fi
if [ "$(git -C "$source_dir" rev-parse HEAD)" != "$ref" ]; then
  echo "::error::${source_dir} is not at the commit in .sounds-version." >&2
  exit 1
fi

shopt -s nullglob
sounds=("$source_dir"/sfx/*.ogg)
if [ ${#sounds[@]} -eq 0 ]; then
  echo "::error::No sounds in ${source_dir}/sfx." >&2
  exit 1
fi
mkdir -p "$TARGET"
cp "${sounds[@]}" "$TARGET/"
echo "Private sounds: ${#sounds[@]} files from ${ref:0:7}"
