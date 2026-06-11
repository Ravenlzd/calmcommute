# CalmCommute

CalmCommute is a SwiftUI demo app about privacy-aware, stress-aware commuting. It lets a user calculate a route, compare a calmer option, save trip history, control sensitive signal groups, and sync consented commute snapshots to a local laptop dashboard.

The app is for course/demo review. It is not a production mobility, health, or tracking product.

CalmCommute automatically sends the current commute snapshot to the local backend dashboard when the app opens, including route, ETA, stress, permission, and enabled signal status. A grey in-app disclosure line and the Privacy tab both explain that backend sync is active.

## Project Structure

- `App/` - app entry point, app icon assets, entitlements, and Info.plist.
- `Views/` - SwiftUI screens for commute planning, history, and privacy controls.
- `Shared/Models/` - commute snapshots, route plans, recommendations, and upload payloads.
- `Shared/Services/` - recommendation logic, backend upload, and Bonjour backend discovery.
- `Shared/ViewModels/` - dashboard state and app behavior.
- `Backend/` - local Node.js laptop dashboard and upload storage.
- `Demo/` - command-line recommendation demo.
- `project.yml` - XcodeGen configuration.

## Requirements

- macOS with Xcode installed.
- iOS 17 simulator or device.
- Node.js for the laptop backend.
- XcodeGen is optional and only needed if regenerating the Xcode project from `project.yml`.

## Build And Run The App

Open the project:

```bash
open CalmCommute.xcodeproj
```

Build from the terminal:

```bash
xcodebuild -project CalmCommute.xcodeproj -scheme CalmCommute -configuration Debug -destination 'generic/platform=iOS Simulator' build
```

Run from Xcode by selecting the `CalmCommute` scheme and an iPhone simulator or device.

## Run The Backend

Run the backend before opening the iOS app if you want uploads to appear in the laptop dashboard.

Recommended for the final demo on a physical iPhone:

```bash
Scripts/start-network-backend.sh
```

This starts the Node backend, exposes the dashboard at `http://localhost:8080`, and advertises `_calmcommute._tcp` from the Mac so the iPhone app can discover it automatically on the same Wi-Fi network.

Confirm it is running:

```bash
curl -fsS http://127.0.0.1:8080/api/health
```

Open the dashboard:

```text
http://localhost:8080
```

Stop the backend and Bonjour advertisement:

```bash
Scripts/stop-network-backend.sh
```

If you want to keep the Bonjour advertisement in the foreground while testing, use:

```bash
Scripts/run-network-backend.sh
```

Keep that terminal open. Press `Ctrl+C` when finished.

Start the backend directly with Node:

```bash
node Backend/server.js
```

No `npm install` step is required because the backend only uses built-in Node modules.

Open the dashboard:

```text
http://localhost:8080
```

The direct Node run also tries to advertise Bonjour with `dns-sd`. Keep the phone and laptop on the same Wi-Fi network and allow iOS Local Network access if prompted.

Useful backend endpoints:

- `GET /` - dashboard page.
- `GET /api/health` - backend health check.
- `GET /api/latest` - latest uploaded commute payload.
- `GET /api/uploads` - all stored uploads.
- `POST /api/commutes` - save a commute payload.
- `DELETE /api/uploads` - clear dashboard uploads.

Uploads are stored in `Backend/uploads.json`.

### If The Phone Dashboard Is Empty

1. Start the backend with `Scripts/start-network-backend.sh`.
2. Confirm the Mac can see it:

```bash
curl -fsS http://127.0.0.1:8080/api/health
```

3. Find the Mac Wi-Fi IP address:

```bash
ipconfig getifaddr en0
```

4. On the iPhone, open `http://YOUR_MAC_IP:8080` in Safari. If it does not load, the phone cannot reach the Mac on the network.
5. Confirm iOS Local Network access is allowed for CalmCommute, then restart the app and start a trip or change commute details to trigger a sync.

Do not use `localhost` on a physical iPhone. On the phone, `localhost` points to the phone itself, not the Mac.

## Course Server Copy

If the professor-provided SSH aliases are installed in `~/.ssh/config`, copy the project to a course server with:

```bash
Scripts/deploy-to-course-server.sh nice
Scripts/deploy-to-course-server.sh spy
```

The script uses SSH only for transfer. Private keys stay outside this repository.

## Run The Command-Line Demo

```bash
swiftc Demo/CalmCommuteDemo.swift Shared/Models/CommuteSnapshot.swift Shared/Models/CommuteRecommendation.swift Shared/Services/CommuteRecommendationEngine.swift -o Demo/calmcommute-demo
./Demo/calmcommute-demo
rm Demo/calmcommute-demo
```

## Final Demo Checklist

1. Start `Scripts/start-network-backend.sh`.
2. Build and run the iOS app.
3. Confirm the grey backend-sync disclosure appears when the app opens.
4. On the Commute tab, search a destination and calculate a route.
5. Switch between Current and Calmer route options.
6. Change the stress level and confirm the recommendation text updates.
7. Start and finish a trip, then verify it appears in History.
8. Change the movement mode and confirm the route recalculates instead of falling back to an uncalculated distance.
9. Open Privacy and toggle sensitive signal groups.
10. Confirm Backend Sync shows the information sent to the local dashboard.
11. Tap Delete commute data and confirm local history is cleared; if the backend is reachable, dashboard uploads are cleared too.
12. Open `http://localhost:8080` to confirm backend upload and deletion behavior.

## Scope Notes

- Route search uses Apple MapKit where available.
- Health, Bluetooth, motion, and location signals are limited to demo-safe app behavior and permission prompts.
- The laptop backend is a local development dashboard. Do not expose it to the public internet.
- `Backend/uploads.json` is local demo storage and should stay empty in source control.

## Verification Commands

Run these before delivery:

```bash
node --check Backend/server.js
plutil -lint App/Info.plist App/CalmCommute.entitlements CalmCommute.xcodeproj/project.xcworkspace/xcshareddata/WorkspaceSettings.xcsettings
xcodebuild -project CalmCommute.xcodeproj -scheme CalmCommute -configuration Debug -destination 'generic/platform=iOS Simulator' build
```

Optional backend smoke test while `node Backend/server.js` is running:

```bash
curl -fsS http://127.0.0.1:8080/api/health
curl -fsS http://127.0.0.1:8080/api/uploads
```
