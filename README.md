# PeePal

An iPhone app that finds the best restroom near you that is open now. It covers Boston.

![PeePal logo](FINAL_%3C55%3E/Assets.xcassets/logo.imageset/logo.png)

## What it does

- **Best pick right now.** The nearest open restroom with no passcode and no reported problem, with one button for walking directions.
- **Everything nearby.** A map and a list sorted by distance, with opening hours, ratings and known problems.
- **Search and filters.** Open now, accessible, no passcode, tampons.
- **Contribute.** Rate a place, report a problem, or add a restroom by moving the map under a pin.
- **Siri.** "Find a restroom with PeePal."

Finding a restroom never needs an account. Rating, reporting and adding do.

## Run it

You need Xcode 26 or later. The app runs on iOS 16.4 and later.

1. Clone this repository and open `FINAL_<55>.xcodeproj`.
2. Choose the **PeePal Demo** scheme and an iPhone simulator, then press Run.
3. In the simulator, set Features > Location > Custom Location to 42.3554, -71.0640 (Boston Common).

**PeePal Demo** keeps everything on the device, with invented ratings. Any email and password sign you in.
That only holds when Xcode starts the app: opened later from its icon, the same app uses the team's Firebase project.
**PeePal** uses the team's Firebase project, so anything you add there is seen by everyone.

To run the UI tests, choose PeePal Demo and press Command-U.

## How it is built

SwiftUI with a MapKit map, Firebase Auth (email and password) and Cloud Firestore.

| Folder | What is in it |
|---|---|
| `App` | Start-up, shared state, colours and type, the Siri shortcut |
| `Models` | A restroom, its opening hours, and the 15 starter places |
| `Services` | One interface with two versions: Firebase and demo |
| `Screens` | Welcome, home, details, add, account |

The design rules are in [design.md](design.md).

## Team

A course project by four students in autumn 2024. Redesigned by Serena Shen in December 2026.
