# ServeHub iPhone Demo Handoff

## What to open

Open:

`ServeHub-iOS/ServeHub.xcodeproj`

This project now includes:

- a real iPhone app target
- a shared `ServeHub` scheme
- app icons and accent color assets
- demo mode enabled by default

## First run on a Mac

1. Open `ServeHub.xcodeproj` in Xcode.
2. Select the `ServeHub` target.
3. In `Signing & Capabilities`, choose your Apple Team.
4. Connect the iPhone and select it as the run destination.
5. Press Run.

## Demo behavior

The packaged build is set up for phone testing without the backend.

`ServeHub/Info.plist` currently has:

- `ServeHubDemoMode = true`
- `ServeHubAPIBaseURL = http://127.0.0.1:8080/api/v1`

When demo mode is on, the app boots straight into seeded data:

- home feed
- browse feed
- liked providers
- bookings
- profile
- provider details
- booking flow

## Switching to the live backend later

On the Mac, edit `ServeHub/Info.plist`:

1. Set `ServeHubDemoMode` to `false`.
2. Change `ServeHubAPIBaseURL` from `127.0.0.1` to a URL the phone can reach.

Important:

- `127.0.0.1` on the phone points to the phone itself, not your Mac.
- For local backend testing, use your Mac's LAN IP, for example:
  `http://192.168.1.25:8080/api/v1`

## Notes

- The target is configured for `iPhone` deployment on iOS 17+.
- If Xcode asks to trust the developer on-device, approve that on the phone.
- If signing fails, it is usually just the Team or bundle identifier that needs adjustment in Xcode.
