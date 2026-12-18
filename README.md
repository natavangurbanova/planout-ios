<img src="Docs/icon.png" width="96" alt="Planout app icon">

# Planout: Evening Planner

Can't decide where to go tonight? Answer a few quick questions and Planout builds one complete evening from real places near you, with times, costs and walking distances.

**[Download on the App Store](https://apps.apple.com/us/app/planout-evening-planner/id6817406078)** · iPhone · iOS 26+

<p>
  <img src="Docs/1-home.jpg" width="19%" alt="Home screen">
  <img src="Docs/2-moods.jpg" width="19%" alt="Choosing a mood">
  <img src="Docs/3-plan.jpg" width="19%" alt="A finished evening plan">
  <img src="Docs/4-explore.jpg" width="19%" alt="Exploring places nearby">
  <img src="Docs/5-tonight.jpg" width="19%" alt="Tonight's plan at a glance">
</p>

## Features

- **One plan, not a list.** One to four stops in a sensible order, each with a time, an estimated cost and the reason it fits.
- **Real places.** Every stop comes from a MapKit search around you or a city you choose.
- **Swap a stop.** Each stop can have a backup you can switch to.
- **Share and save.** Send a plan as a link or an image, or add it to your calendar.
- **Explore.** Browse places by category and build an evening around one of them.
- **Works without AI.** AI planning needs your consent, and an on-device planner covers the rest.

## Tech

| | |
|---|---|
| UI | SwiftUI only, no UIKit |
| Architecture | MVVM with `@Observable`, main-actor isolation by default |
| Data | SwiftData, Keychain |
| Apple frameworks | MapKit, WeatherKit, EventKit, AuthenticationServices |
| Sign-in | Sign in with Apple, Google OAuth with PKCE |
| Subscriptions | RevenueCat |
| Analytics and crashes | Firebase |
| AI | OpenAI, behind a Cloudflare Worker, so no AI key ships in the app |

## How a plan is made

1. `PlanBrief` turns the answers into a short brief.
2. `EveningBlueprint` outlines the evening as timed roles, such as dinner, then a walk.
3. `VenueScout` finds real places for each role.
4. `AIPlanner` asks the AI for its best picks per stop. It can only choose from the places found.
5. `EveningComposer` chooses the most walkable combination of those picks.
6. `EveningBuilder` fills any gaps, sets the times and adds backups.

Without AI, `PlanGenerator` builds the plan on the device.

## Project structure

```
Planout/
├── App/       entry point, root view, navigation
├── Core/      models, services, stores, design system
└── Screens/   one folder per feature: view, view model, components
```

## Running it

Open `Planout.xcodeproj` in a recent Xcode with the iOS 26 SDK and run it on a simulator. To skip sign-in in Debug, add the launch argument `-PreviewSession`.

API keys and the server address are left blank in this repository, so AI planning, plan links, purchases, Google sign-in, feedback and analytics are off. Running on a device needs your own development team and bundle identifier.

## Author

Designed and built by **Natavan Gurbanova** · [GitHub](https://github.com/natavangurbanova)

© 2026 Natavan Gurbanova. All rights reserved. The code is published for viewing as a portfolio project.
