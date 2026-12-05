# VibeTipper

A free iOS tip calculator. Skip the percentage math and pick an emoji vibe instead.

There are six tip levels, from a skull (5%) to a crown (30%). Each vibe has a pool of rotating phrases. You can split the bill (up to 4 ways), round the total up to the next dollar, and share the result. There are no ads and no tracking. A voluntary tip jar uses StoreKit consumable in-app purchases.

The app is on the [App Store](https://apps.apple.com/app/id6760338932). Support and the privacy policy live in [vibetipper-support](https://github.com/akmca1567/vibetipper-support).

![Screenshot 1](Screenshots/01.png)
![Screenshot 2](Screenshots/02.png)
![Screenshot 3](Screenshots/03.png)

More App Store screenshots are in `Screenshots/`, along with a short preview video (`Screenshots/preview-886x1920.mp4`).

## How it works

1. Enter the bill total (type digits; the app formats cents automatically).
2. Tap the emoji that matches the service.
3. See the recommended tip and total.
4. Optionally round up or split among up to 4 people.

## Build

- Xcode 15 or later
- iOS 17.0 or later

1. Open `VibeTipper.xcodeproj` in Xcode.
2. Select the VibeTipper target, open Signing & Capabilities, and choose your Apple Developer team. The checked-in project leaves `DEVELOPMENT_TEAM` empty on purpose.
3. Select an iPhone simulator or a connected device.
4. Build and run (Cmd+R).

Previews are available in `ContentView.swift`. The bundle ID is `com.manderson.vibetipper`. If you are not the original developer, change the bundle ID before signing.

In-app purchase product IDs used by the tip jar:

- `com.manderson.vibetipper.nice`
- `com.manderson.vibetipper.amazing`
- `com.manderson.vibetipper.legendary`

Those products only resolve for the App Store listing above.

## More of my work

- [v100-quiet-cooling](https://github.com/akmca1567/v100-quiet-cooling): Parametric 3D-printed quiet cooling manifold for passive Tesla V100 PCIe cards.
- [grok-bot-team](https://github.com/akmca1567/grok-bot-team): Sanitized public specs for the Grok Bot team I run daily.
- [GitHub profile](https://github.com/akmca1567)

## License

[MIT](LICENSE), Copyright 2026 akmca1567.
