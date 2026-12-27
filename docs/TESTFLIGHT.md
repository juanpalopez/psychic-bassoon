# Share the game with TestFlight

TestFlight is Apple's app for beta versions. You upload a build from your Mac, and a friend installs it from a link, with no cable. `docs/IPHONE.md` stays the way to put a build on your own phone.

You need the paid Apple Developer Program, a Mac set up as in `docs/IPHONE.md`, and Xcode 26 or newer (App Store Connect refuses older ones).

## One-time setup

1. **Sign in to Xcode** with the paid Apple account: Xcode → Settings → Accounts → **+**.
2. **Save the paid team's id.** Copy it from [developer.apple.com/account](https://developer.apple.com/account) → Membership details, and never commit it:

   ```bash
   mkdir -p ~/.config/pkd
   echo YOURTEAMID > ~/.config/pkd/testflight_team_id
   ```

3. **Create the app record.**
   - Register the bundle id: [Identifiers](https://developer.apple.com/account/resources/identifiers/list) → **+** → App IDs → App. Description `Kingdom of the Fold`, explicit bundle id `com.juanpalopez.kingdomofthefold`, no capabilities.
   - In [App Store Connect](https://appstoreconnect.apple.com/apps) choose **+** → New App: platform iOS, name `Kingdom of the Fold`, that bundle id, and any SKU, for example `kingdom-of-the-fold`. App Store names are unique; if it is taken, add a few words (the name can change later).

The bundle id can never change once a build is uploaded. To use another one, set `PKD_BUNDLE_ID` on every run.

## Upload a build

```bash
git checkout main && git pull
scripts/ios-testflight.sh
```

It exports with Godot, archives, signs for the App Store, checks the signature and uploads. `PKD_CHECK_ONLY=1` stops before the upload. The build number is the UTC time, so every upload is newer than the last. It stops if the private sounds cannot be fetched; `PKD_PUBLIC_SOUNDS=1` builds without them. The signature check is on a copy signed just before; Xcode signs the same archive again for the upload. Apple then processes the build and emails you.

## Invite a friend

In App Store Connect → your app → **TestFlight**:

1. Next to Internal Testing, choose **+** and make a group with yourself in it. Apple wants one before an external group, and you can test at once.
2. Next to External Testing, choose **+** and name the group, for example `Friends`.
3. In that group choose **Add Builds**, pick the build, write what to test, fill in the feedback email and contact details, and submit it for review.
4. After Apple approves the build, open the group's **Testers** tab and choose **Create Public Link**. Send the link to your friend, who installs the TestFlight app and opens the link.

The first build of a version gets a full review; later builds of it may not. A build stops working after 90 days, so upload a new one before then.

## When something goes wrong

| Message | Fix |
| --- | --- |
| `signing failed` | Xcode is not signed in to the paid account, a new agreement waits on developer.apple.com, or another team holds the bundle id. |
| `the signature is not valid`, or Apple's `Invalid Signature` | Xcode signs wrongly when the team's name has an accent ([Apple's thread](https://developer.apple.com/forums/thread/843700)). Ask Apple Developer Support to write the team name without it, revoke the old distribution certificates, and run the script again. |
| `the upload failed` | Usually there is no app record for the bundle id (step 3 of the setup). |
