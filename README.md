English | [中文](./README.zh.md)

- [Download](#download)
- [Features](#features)
- [Arrival animation](#arrival-animation)
- [Floating widgets](#floating-widgets)
- [Requirements](#requirements)
- [Generate and run the project](#generate-and-run-the-project)
- [Data and sync](#data-and-sync)
- [Development and contributing](#development-and-contributing)
- [Project structure](#project-structure)

Its Time To Go is a native macOS countdown app that shows the remaining time until an event in always-on-top floating widgets.

## Download

Latest ad-hoc DMG:

```text
https://github.com/Samuel-luo/its-time-to-go/releases/latest/download/ItsTimeToGo.dmg
```

After downloading, drag the app to Applications. On first launch, open **System Settings → Privacy & Security** and choose **Open Anyway**.

## Features

- Create, edit, disable, and delete countdown events
- One-time, daily, and weekly recurrence
- One-time events move to the Completed group after they finish
- Add any number of always-on-top floating widgets from the app
- Drag the widget body to move it
- Resize only from the bottom-right corner
- Save widget position, size, and visibility automatically
- Full-screen arrival animation with deep-space aurora, stardust, and a rotating halo; click anywhere or press Esc to close
- Right-click a widget: delete it for a one-time event, or advance to the next cycle after a recurring round ends; also remove a widget if the event is gone or unavailable
- Deleting an event also deletes every floating widget linked to it

## Arrival animation

While the app is running, an event that reaches its target time shows a full-screen reminder:

- Deep-space gradient, drifting aurora, stardust, and a slowly rotating halo
- Large remaining-time digits, event name, date, and recurrence type
- Click anywhere, click Got it, or press Esc to close
- Simultaneous arrivals queue one after another
- Events that already expired before launch do not replay
- Recurring events remind on every cycle
- Preview the animation from **Its Time To Go → Preview arrival animation**

## Floating widgets

Floating widgets are `NSPanel` windows created with **Add floating widget**. They stay above ordinary windows:

- Every area except the bottom-right corner is used for dragging
- The bottom-right corner is the only resize handle
- Event content and links stay managed in the app
- Right-click: delete the widget for a one-time event; after a recurring round ends, right-click to enter the next cycle; also remove a widget if the event is gone or unavailable
- After a recurring round ends, the widget shows that the round is over, then advances automatically after 10% of the cycle has passed

This app does not provide system desktop widgets (WidgetKit).

## Requirements

- macOS 14 or later
- Xcode 16 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Generate and run the project

```bash
xcodegen generate
open ItsTimeToGo.xcodeproj
```

Run unit tests:

```bash
xcodebuild -project ItsTimeToGo.xcodeproj -scheme ItsTimeToGo test
```

Build a local ad-hoc DMG:

```bash
./Scripts/build-dmg.sh
```

The output is `build/ItsTimeToGo.dmg`. This package is ad-hoc signed and is meant for local use or small-scale sharing. A downloaded copy still needs **Open Anyway** in System Settings → Privacy & Security.

The project currently sets a development team in `project.yml`. Change `DEVELOPMENT_TEAM` when you switch teams. The app stores data in this App Group:

```text
$(TeamIdentifierPrefix)com.luoshuneng.ItsTimeToGo
```

The build expands `$(TeamIdentifierPrefix)` to the current development team ID.

If you use your own bundle ID, change only:

- `project.yml`

## Data and sync

Events and floating-widget state are stored as versioned JSON in the App Group container.

- The app reads and writes the data
- Floating widgets sync immediately in the app process

Events are linked by UUID. Floating widgets do not store a copy of the event name, so renaming or retiming an event does not break existing links.

## Development and contributing

See [DEVELOPMENT.md](./DEVELOPMENT.md) for local development and [CONTRIBUTING.md](./CONTRIBUTING.md) for contribution rules. Questions and ideas go to Discussions. Bugs and feature requests go to Issues. Code changes go to pull requests. An issue is optional.

## Project structure

```text
Sources/
├── App/               # Main app, event management, and floating windows
└── Shared/            # Models, storage, and countdown views
```

The Xcode project is generated from `project.yml`. The generated `.xcodeproj` is not committed.

Its Time To Go shows countdowns in always-on-top floating widgets. Generate the Xcode project with XcodeGen for local development, and download the latest DMG from GitHub Releases when you need an installer.
