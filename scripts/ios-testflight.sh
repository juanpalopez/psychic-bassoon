#!/usr/bin/env bash
# Builds the game for TestFlight and uploads it to App Store Connect (macOS with Xcode only).
#
#   scripts/ios-testflight.sh                      # build, check the signature, upload
#   PKD_CHECK_ONLY=1 scripts/ios-testflight.sh     # build and check, upload nothing
#
# It needs the paid Apple Developer Program, that Apple account signed in to Xcode, and an app
# record in App Store Connect with the same bundle id. The guide is docs/TESTFLIGHT.md.
#
#   PKD_TEAM_ID     the paid team's id (default: ~/.config/pkd/testflight_team_id). A file of its
#                   own, because scripts/ios-run.sh may still use the free Personal Team.
#   PKD_BUNDLE_ID   the app's bundle id (default below); it can never change after an upload
#   PKD_BUILD       the build number (default: the UTC time, so each upload is higher)
#   PKD_ARCHIVES    the folder that gets a pkd-testflight folder, emptied on every run, outside iCloud's folders (default: Xcode's DerivedData)
#   PKD_PUBLIC_SOUNDS  1 builds even when the private sounds cannot be fetched
#   GODOT           the Godot binary (default: godot on PATH, or /Applications/Godot.app)
set -euo pipefail

# Not the id of scripts/ios-run.sh: a free Personal Team may hold that one, and this way the
# TestFlight game and a cable build sit side by side on the phone.
BUNDLE_ID="${PKD_BUNDLE_ID:-com.juanpalopez.kingdomofthefold}"
DISPLAY_NAME="Kingdom of the Fold"
PROJECT="build/ios/PapercraftKD.xcodeproj"
SCHEME="PapercraftKD"
OUT="${PKD_ARCHIVES:-${HOME}/Library/Developer/Xcode/DerivedData}/pkd-testflight"
PRESET="godot/export_presets.cfg"
TEAM_KEY="application/app_store_team_id"
TEAM_FILE="${HOME}/.config/pkd/testflight_team_id"
MIN_XCODE=26 # App Store Connect refuses older ones since 2026-04-28

cd "$(dirname "$0")/.."

fail() {
  echo "ios-testflight: $*" >&2
  exit 1
}

[ "$(uname -s)" = "Darwin" ] || fail "this script needs macOS with Xcode."
if [ -z "${DEVELOPER_DIR:-}" ] && [ -d /Applications/Xcode.app/Contents/Developer ]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi
xcode="$(xcodebuild -version 2>/dev/null | sed -n 's/^Xcode \([0-9]*\).*/\1/p' || true)"
[ -n "$xcode" ] || fail "xcodebuild not found. Install Xcode from the App Store."
[ "$xcode" -ge "$MIN_XCODE" ] || fail "Xcode ${xcode} is too old: App Store Connect takes Xcode ${MIN_XCODE} or newer."

godot_bin="${GODOT:-}"
if [ -z "$godot_bin" ]; then
  if command -v godot >/dev/null; then
    godot_bin="godot"
  elif [ -x /Applications/Godot.app/Contents/MacOS/Godot ]; then
    godot_bin="/Applications/Godot.app/Contents/MacOS/Godot"
  else
    fail "Godot $(cat .godot-version) not found. Put godot on PATH or set GODOT to the binary."
  fi
fi

team="${PKD_TEAM_ID:-}"
if [ -z "$team" ] && [ -f "$TEAM_FILE" ]; then
  team="$(tr -d '[:space:]' < "$TEAM_FILE")"
fi
[ -n "$team" ] || fail "no team id. Copy it from developer.apple.com/account (Membership details), then:
  mkdir -p ~/.config/pkd && echo YOURTEAMID > ~/.config/pkd/testflight_team_id"
[[ "$team" =~ ^[A-Z0-9]{10}$ ]] || fail "the team id '${team}' is not 10 capital letters and digits."

# "0.1.0-alpha.12" becomes 0.1.0: Apple allows only numbers here
version="$(sed -n 's/.*"\.": *"\([0-9.]*\).*/\1/p' .release-please-manifest.json)"
[ -n "$version" ] || fail "no version in .release-please-manifest.json."
build="${PKD_BUILD:-$(date -u +%Y%m%d%H%M)}"
echo "==> ${DISPLAY_NAME} ${version} (${build}), ${BUNDLE_ID}, commit $(git rev-parse --short HEAD)"

echo "==> Adding the private sounds"
scripts/add-private-sounds.sh || fail "the private sounds could not be added: read the line above."
# without access that script only warns, but testers should hear the real game
compgen -G "godot/private_sounds/*.ogg" >/dev/null || [ "${PKD_PUBLIC_SOUNDS:-}" = "1" ] \
  || fail "the private sounds are missing (see the warning above). PKD_PUBLIC_SOUNDS=1 builds without them."

# The team id goes into the preset for the export only, and the committed file always comes back.
backup="$(mktemp "${TMPDIR:-/tmp}/pkd-preset.XXXXXX")"
cp "$PRESET" "$backup"
restore_preset() {
  if [ -f "$backup" ]; then
    cat "$backup" > "$PRESET"
    rm -f "$backup"
  fi
}
trap restore_preset EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
sed "s|^${TEAM_KEY}=.*|${TEAM_KEY}=\"${team}\"|" "$backup" > "$PRESET"

echo "==> Exporting the Xcode project with Godot"
rm -rf build/ios "$OUT"
mkdir -p build/ios "$OUT"
"$godot_bin" --headless --path godot --import || fail "the Godot import failed: read the ERROR lines above."
"$godot_bin" --headless --path godot --export-release iOS "../${PROJECT}" \
  || fail "the Godot export failed: read the ERROR lines above (a missing template: Editor → Manage Export Templates)."
restore_preset
[ -d "$PROJECT" ] || fail "Godot did not write ${PROJECT}."

echo "==> Archiving with xcodebuild"
# Unsigned here, signed for the App Store in the next step: signing an archive for development
# would need a device registered with the new team. The game has no entitlements to lose.
archive="${OUT}/game.xcarchive"
xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
  -destination "generic/platform=iOS" -derivedDataPath "${OUT}/derived" -archivePath "$archive" \
  DEVELOPMENT_TEAM="$team" CODE_SIGNING_ALLOWED=NO PRODUCT_BUNDLE_IDENTIFIER="$BUNDLE_ID" \
  MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build" \
  "INFOPLIST_KEY_CFBundleDisplayName=${DISPLAY_NAME}" archive \
  || fail "the archive failed: read the xcodebuild errors above."

# export_archive <export|upload>
export_archive() {
  cat > "${OUT}/${1}.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>${1}</string>
  <key>teamID</key><string>${team}</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
PLIST
  xcodebuild -exportArchive -archivePath "$archive" -exportPath "${OUT}/${1}" \
    -exportOptionsPlist "${OUT}/${1}.plist" -allowProvisioningUpdates
}

echo "==> Signing for the App Store"
export_archive export \
  || fail "signing failed. Sign in with the paid Apple account in Xcode → Settings → Accounts, accept any new agreement on developer.apple.com/account, and check that ${BUNDLE_ID} belongs to your team."

# Xcode signs wrongly when the team's name has an accent, and Apple only says so after the
# upload ("Invalid Signature"): https://developer.apple.com/forums/thread/843700
echo "==> Checking the signature"
ipa="$(find "${OUT}/export" -name '*.ipa' | head -n 1)"
[ -n "$ipa" ] || fail "no .ipa in ${OUT}/export."
unzip -q "$ipa" -d "${OUT}/check"
codesign --verify --deep --strict --verbose=2 "${OUT}"/check/Payload/*.app \
  || fail "the signature is not valid, so Apple would refuse this build. If your team's name has an accent, see docs/TESTFLIGHT.md, 'When something goes wrong'."

if [ "${PKD_CHECK_ONLY:-}" = "1" ]; then
  echo "Done: the build is good and nothing was uploaded."
  exit 0
fi

echo "==> Uploading to App Store Connect"
# Xcode signs the same archive again here, with the same certificate as the copy just checked.
export_archive upload \
  || fail "the upload failed. Is there an app record for ${BUNDLE_ID} in App Store Connect (docs/TESTFLIGHT.md, step 3)?"
echo "Done. Apple processes the build and emails you; then it shows in App Store Connect → TestFlight."
