#!/usr/bin/env bash
# Brings the private sound effects into godot/private_audio/ (git-ignored), so a build can
# carry them. The ElevenLabs terms allow them inside the game but not as separate files, so
# they live in a private repository and never in this one (docs/art/AUDIO.md).
#
#   scripts/fetch-private-audio.sh
#
# Access: in CI the read-only deploy key in PKD_AUDIO_DEPLOY_KEY (the release build only);
# on your own machine your `gh` login. Without either, the script says so and exits 0: the
# game then plays the sounds of this repository. With access, a failed fetch or a file that
# does not match scripts/private-audio.sha256 is an error, so a release cannot lose them
# silently.
#
# The commit below and that list are pinned together, so a build is repeatable. To take new
# sounds, change both. PKD_AUDIO_REMOTE, PKD_AUDIO_COMMIT, PKD_AUDIO_LIST and PKD_AUDIO_DEST
# are for the tests.
set -euo pipefail

cd "$(dirname "$0")/.."

REPO="juanpalopez/kingdom-of-the-fold-audio"
COMMIT="${PKD_AUDIO_COMMIT:-5b73a7533f77046da59462f42b6be9dab874c1f5}"
LIST="${PKD_AUDIO_LIST:-$PWD/scripts/private-audio.sha256}"
DEST="${PKD_AUDIO_DEST:-$PWD/godot/private_audio}"
# github.com's published SSH host key (`gh api meta`), so the fetch trusts no other host
HOST_KEY="github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl"

notice() {
  if [ -n "${GITHUB_ACTIONS:-}" ]; then
    echo "::notice::fetch-private-audio: $*"
  else
    echo "fetch-private-audio: $*"
  fi
}

fail() {
  echo "fetch-private-audio: $*" >&2
  exit 1
}

# Whether directory $1 holds exactly the listed files.
matches() {
  [ -d "$1" ] || return 1
  (cd "$1" && shasum -a 256 -c "$LIST" >/dev/null 2>&1) || return 1
  [ "$(find "$1" -name 'sfx_*.ogg' | wc -l)" -eq "$(wc -l < "$LIST")" ]
}

[ -s "$LIST" ] || fail "the file list ${LIST} is missing."
if matches "$DEST"; then
  notice "the private sounds are already there."
  exit 0
fi
# anything else in there is from another commit: never build with it
rm -f "$DEST"/sfx_*.ogg "$DEST"/sfx_*.ogg.import

work="$(mktemp -d "${TMPDIR:-/tmp}/pkd-audio.XXXXXX")"
trap 'rm -rf "$work"' EXIT

url="${PKD_AUDIO_REMOTE:-}"
if [ -n "${PKD_AUDIO_DEPLOY_KEY:-}" ]; then
  (umask 077 && printf '%s\n' "$PKD_AUDIO_DEPLOY_KEY" > "$work/key")
  echo "$HOST_KEY" > "$work/known_hosts"
  export GIT_SSH_COMMAND="ssh -i '$work/key' -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile='$work/known_hosts'"
  url="${url:-git@github.com:${REPO}.git}"
elif [ -z "$url" ]; then
  # CI's own token cannot read the private repository, so only a person's login counts
  if [ -z "${CI:-}" ] && command -v gh >/dev/null && gh api "repos/${REPO}" --silent >/dev/null 2>&1; then
    url="https://github.com/${REPO}.git"
  else
    notice "no access to the private sounds: this build plays the public sounds."
    exit 0
  fi
fi

git init -q "$work/repo"
git -C "$work/repo" -c credential.helper= -c 'credential.helper=!gh auth git-credential' \
  fetch -q --depth 1 "$url" "$COMMIT" || fail "could not fetch commit ${COMMIT} of the private sounds."
git -C "$work/repo" checkout -q FETCH_HEAD
[ "$(git -C "$work/repo" rev-parse HEAD)" = "$COMMIT" ] || fail "the fetched commit is not ${COMMIT}."
(cd "$work/repo/sfx" && shasum -a 256 -c "$LIST" >/dev/null) \
  || fail "the fetched files do not match ${LIST}."

mkdir -p "$DEST"
while read -r _ name; do
  cp "$work/repo/sfx/$name" "$DEST/$name"
done < "$LIST"
matches "$DEST" || fail "${DEST} does not match ${LIST} after the copy."
notice "copied $(wc -l < "$LIST" | tr -d ' ') private sounds."
