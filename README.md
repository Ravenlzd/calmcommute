# CalmCommute

CalmCommute is a SwiftUI starter app for a stress-aware smart commute companion. It is based on the provided brief and focuses on three things:

- understanding commute stress signals
- suggesting calmer routes or departure times
- keeping sensitive history under the user's control

## What's included

- an Xcode-ready app structure powered by `XcodeGen`
- a SwiftUI dashboard demo with mock commute data
- a reusable recommendation engine in plain Swift
- a command-line demo you can run without Xcode

## Project structure

- `project.yml` generates the Xcode project
- `App/` contains app entry setup
- `Shared/` contains models, services, theme, and preview data
- `Views/` contains the SwiftUI screens
- `Demo/` contains a small terminal demo of the recommendation logic

## Open in Xcode

1. Install Xcode.
2. Install XcodeGen if needed: `brew install xcodegen`
3. From this folder run: `xcodegen generate`
4. Open `CalmCommute.xcodeproj`
5. Build and run on an iPhone simulator

## Run the local demo

From the repo root:

```bash
swiftc Demo/CalmCommuteDemo.swift Shared/Models/CommuteSnapshot.swift Shared/Models/CommuteRecommendation.swift Shared/Services/CommuteRecommendationEngine.swift -o Demo/calmcommute-demo
./Demo/calmcommute-demo
```

## Run the laptop backend

Start the backend from the repo root:

```bash
node Backend/server.js
```

Open the dashboard on your Mac:

```text
http://localhost:8080
```

The terminal also prints a `Phone URL`, for example `http://192.168.1.20:8080`. Put that URL into the app under `Privacy > Laptop Backend`, then tap `Save backend address`.

On the iPhone, calculate a route and tap `Save` in the commute screen. The laptop dashboard will show the latest consented payload.

## Notes

- The current app uses mock data so the UI is stable and demo-ready.
- The brief mentions location, motion, HealthKit, Bluetooth, and communication signals. Permission copy and placeholders are included, but live integrations are intentionally not wired yet.
- Data handling is designed around local storage and user-controlled deletion, matching the brief's local cache requirement.

## Data which can be gathered using the app
- Precise location history
- Reveals home, university, workplace, routines, religion, nightlife, doctor visits, and who the user may spend time with.
- Motion and activity patterns
- Shows whether the user walks, drives, cycles, is stationary, or is likely stuck in traffic.

- Bluetooth surroundings
- Nearby car systems, headphones, smartwatch, campus devices, or repeated devices can imply who the user is with and whether they’re commuting alone.

- Wi‑Fi network history
Seen SSIDs can expose home, dorm, office, favorite cafes, and frequently visited places.

- Battery state and charging habits
Can reveal when the user is home, in a car, asleep, or following a routine.

- Device language, locale, timezone shifts
Can hint at nationality, travel behavior, and movement across places.

- Calendar access
Class schedules, meetings, deadlines, commute destinations, and daily routines.

- Contacts
Social graph, close relationships, emergency contacts, likely home/work links.

- Notifications metadata
Not necessarily full message content, but which apps notify most, when, and how often can reveal habits and stress periods.

- Music listening behavior
Mood, activity, commute start times, emotional patterns, and recurring daily rhythms.

- Health data
Heart rate, walking steadiness, sleep timing, stress indicators, and changes tied to commute conditions.

- Microphone context
Ambient noise can suggest traffic, train stations, classrooms, crowds, or conversation presence.

- Camera or photo metadata
Timestamps and locations in photos can reinforce routine tracking.

- Search and in-app interaction behavior
What routes are checked, what times are changed, how often the user hesitates, and which commute options they avoid.

- Typing speed and tap behavior
Can suggest stress, rushing, distraction, or motor patterns.

- IP address and coarse network location
Another way to estimate where the user is, even without precise GPS.

- Background usage times
When the app wakes up, when the phone is unlocked, and when commute checks happen can reveal routine.
