English | [中文](./DEVELOPMENT.zh.md)

- [Local development](#local-development)
- [Test](#test)
- [Package a DMG](#package-a-dmg)
- [Pull request](#pull-request)
- [Publish a GitHub Release](#publish-a-github-release)
- [Summary](#summary)

```mermaid
flowchart TD
  A[Edit project.yml or Sources] --> B[xcodegen generate]
  B --> C[Run or test locally]
  C --> D[Open a pull request]
  D --> E[PR CI alls-green]
  E --> F[Squash merge to main]
  F --> G[Push a v*.*.* tag]
  G --> H[Release workflow uploads the ad-hoc DMG]
```

This is a native macOS app. XcodeGen generates the Xcode project from `project.yml`. The generated `.xcodeproj` is not committed.

## Local development

Need macOS 14+, Xcode 16+, and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
xcodegen generate
open ItsTimeToGo.xcodeproj
```

When you change the development team, update `DEVELOPMENT_TEAM` in `project.yml`.

## Test

```bash
xcodebuild -project ItsTimeToGo.xcodeproj -scheme ItsTimeToGo test
```

## Package a DMG

```bash
./Scripts/build-dmg.sh
```

The script generates the Xcode project, builds a Release app with an ad-hoc identity, and writes `build/ItsTimeToGo.dmg`. Do not commit `build/`.

An ad-hoc signature has no Team ID. The current system refuses App Group access for that signature, so the app stores data in Application Support inside the sandbox. A downloaded copy still needs **Open Anyway** in System Settings → Privacy & Security.

## Pull request

After you open a pull request, [`.github/workflows/pr-ci.yml`](.github/workflows/pr-ci.yml) installs XcodeGen, generates the project, and runs tests. `alls-green` aggregates the results. The required check is `alls-green`.

## Publish a GitHub Release

Merging to `main` does not publish a package. After the version to ship is ready, push a tag such as `v1.3.0`.

[`.github/workflows/release.yml`](.github/workflows/release.yml) builds an ad-hoc DMG and creates a GitHub Release. Each release uploads two files:

- `ItsTimeToGo-1.3.0.dmg`: the archive for that version
- `ItsTimeToGo.dmg`: the fixed filename used by the latest download link

Latest download URL:

```text
https://github.com/Samuel-luo/its-time-to-go/releases/latest/download/ItsTimeToGo.dmg
```

## Summary

Edit `project.yml` or the source, then generate the project with XcodeGen. After local tests pass, open a pull request and wait for `alls-green` before squash merging to `main`. Build a local ad-hoc DMG with `./Scripts/build-dmg.sh`. Push a version tag when you want a GitHub Release with the DMG.
