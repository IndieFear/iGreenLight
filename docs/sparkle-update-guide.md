# Updating iGreenLight on macOS

[Review the implementation](https://github.com/IndieFear/iGreenLight/commit/d07d6d4) · [Sparkle documentation](https://sparkle-project.org/documentation/) · [Sandbox setup](https://sparkle-project.org/documentation/sandboxing/)

The proposed Mac menu item **iGreenLight → Check for Updates…** works before the project has a signing key. A maintainer can enable in-app installation later, using the existing notarized disk image. The iPhone and iPad update process stays the same.

## What users see

```mermaid
flowchart TD
    A["Check for Updates…"] --> B{"Stream active?"}
    B -->|Yes| C["Ask the player to try later"]
    B -->|No| D{"Publisher key in this build?"}
    D -->|No| E["Compare installed version with latest stable GitHub tag"]
    E --> F["If newer, offer to open the official release page"]
    F --> G["User downloads and installs the DMG when available"]
    D -->|Yes| H["Sparkle reads appcast.xml"]
    H --> I["If newer, show notes and ask before installing"]
    I --> J["Download, verify, install and relaunch"]
```

| | Without a Sparkle key | With a key and published feed |
|---|---|---|
| Version comparison | GitHub release tag and display version | Sparkle build number |
| Scheduled checks | Off | Optional, daily |
| Installation | Manual from GitHub Releases | User confirms in Sparkle |
| During a stream | Suppress results and block new checks | Check before starting and before proceeding with an update |

A GitHub release can exist before its Mac DMG is attached. The manual check tells the user when that happens. A local build may contain changes that the official download does not include.

## Publishing a Mac update

```mermaid
flowchart LR
    A["Build and notarize the app"] --> B["Sign, notarize and staple the DMG"]
    B --> C["Generate appcast.xml with the DMG signature"]
    C --> D["Upload DMG and checksums to the versioned release"]
    D --> E["Replace appcast.xml on the mac-updates prerelease"]
```

1. The release maintainer generates a Sparkle EdDSA key once. Keep the private key in the release Mac’s Keychain and back it up securely. Only the public key goes into the app.
2. Create a mutable prerelease tagged `mac-updates` for the feed. Keep it separate from the latest stable release so the manual checker continues to find the app.
3. Increment `CFBundleVersion` for each update. Build with the same public key. Optional HTML release notes can accompany the DMG.
4. The proposed release script verifies the local signing key matches the app, generates the feed and uploads the disk image before advertising it. [Detailed commands](https://github.com/IndieFear/iGreenLight/blob/d07d6d4/CONTRIBUTING.md#mac-updates).

The first build containing the publisher key must be installed manually. Publishing a feed alone cannot enable Sparkle in an older build without that key.

## Review checklist

- [x] Compile the Mac target and run the three focused update tests against the 0.7.1 base.
- [ ] Check the manual flow with an older build, an up-to-date build and an unavailable network.
- [ ] Start Remote Play and cloud gaming while a check is in flight and verify that no update prompt interrupts the stream.
- [ ] Use two signed, notarized builds with increasing build numbers to test install and relaunch. Check that a modified disk image is rejected.

The main decision for maintainers is whether to take on a signing key and a persistent feed. The manual GitHub check can also be reviewed as a smaller first step.
