# Bill Tracker

An iOS app for searching US state legislation, reading a bill's sponsors and action history, and keeping a watchlist that flags bills updated since you last looked.

Term project for CSCI 395, *iOS Development* (Hunter College, CUNY, Fall 2026). Built with SwiftUI, SwiftData and the [Open States v3 API](https://v3.openstates.org/docs/), using Apple frameworks only, with no third-party packages.

## Features

- **Search:** pick a state and enter a keyword. Results show the bill's identifier, title, latest action and when it was last updated. More pages load as you scroll.
- **Bill detail:** full title, state and session, sponsors (name, party, primary or cosponsor) and a dated action history.
- **Watchlist:** bookmark a bill to watch it. When the watchlist appears or you pull to refresh, each watched bill is re-fetched, and an "Updated" badge appears if it changed since you last opened it. Swipe to unwatch.
- **Offline-friendly state picker:** the state list is cached on disk after the first fetch.
- **Loading, empty and error states** on every screen that calls the API. Error messages cover a bad API key (403) and rate limiting (429).

## How it works

| Folder | Contents |
|---|---|
| `App/` | App entry point with the SwiftData model container, and the root `TabView` (Search and Watchlist, each with its own `NavigationStack`) |
| `Networking/` | `OpenStatesClient`: `URLSession` with async/await, query building with `URLComponents`, status-code-to-error mapping. `APIKey` reads the key from `Info.plist`. |
| `Models/` | `Codable` types for the API responses, a shared date decoder, and `WatchedBill`, the SwiftData model for the watchlist |
| `Views/` | Search (with an `@Observable` view model), Bill detail, Watchlist |
| `Extensions/` | `Date` extension for relative labels such as "Updated 3 days ago" |
| `Fixtures/` | Saved API responses used by SwiftUI previews, so previews never hit the network |

Endpoints used: `GET /jurisdictions` (state picker), `GET /bills` (search) and `GET /bills/ocd-bill/{id}` (detail and watchlist refresh). The API key is sent in the `X-API-KEY` header.

## Running it

Requirements: Xcode 27.3 or later, and iOS 18.6 or later (Simulator or device).

1. Get a free Open States API key at https://openstates.org/accounts/profile/.
2. Copy the example config and add your key:
   ```sh
   cp Secrets.xcconfig.example Secrets.xcconfig
   ```
   Then edit `Secrets.xcconfig` so it reads `OPENSTATES_API_KEY = <your key>`. The file is gitignored.
3. Open `BillTracker.xcodeproj`, choose a simulator, and run.

The key travels from `Secrets.xcconfig` to a build setting, then into `Info.plist`, where the app reads it at runtime. It stays out of source control, but it can still be pulled out of a built app. Fully protecting it would need a server-side proxy, which is beyond the scope of this project.
