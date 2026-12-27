---
type: lesson
date: 2026-12-27
area: tooling
links: ["#760"]
promote: script
promoted-to: scripts/ios-testflight.sh
---
# Check an App Store signature on the Mac before uploading it

## What happened
While preparing the first TestFlight upload, the search for known problems with Godot 4.7.2 and Xcode 27 found uploads that Apple refuses although the archive succeeds. Not seen here yet.

## Evidence
`Invalid Signature. Code failed to satisfy specified code requirement(s).` in https://developer.apple.com/forums/thread/855725; cause and workaround in https://developer.apple.com/forums/thread/843700.

## What we learnt
Godot is not the cause. When the team's name has an accent, Xcode writes it in another Unicode form than the certificate, so the app fails its own requirement.

## Rule next time
Export the .ipa and run `codesign --verify --deep --strict` on the app before any upload to App Store Connect.
