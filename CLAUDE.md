# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

Bounty Highlighter: a **client-side only** Fabric mod for Minecraft 1.21.11 (Java 21, Yarn mappings). It targets a server's `/bounty` GUI (a chest-style `HandledScreen` of player heads). It sends nothing to the server.

## Build

There is no Gradle wrapper committed. CI (`.github/workflows/build.yml`) runs on every push with Temurin 21 and a system Gradle:

```
gradle build --no-daemon        # jar -> build/libs/bounty-highlighter-<mod_version>.jar
```

Locally you can run `gradle wrapper` once and then use `./gradlew build`. There are no tests and no linter configured yet.

Versions (Minecraft, Yarn, Fabric Loader, Fabric API, mod version) live in `gradle.properties`; take them from https://fabricmc.net/develop when bumping. `fabric.mod.json` gets `${version}` expanded from `mod_version` at `processResources` time, and its `depends.minecraft` (`~1.21.11`) must be kept in step with `minecraft_version`.

The root `build.gradle` is the real one (Loom `1.15-SNAPSHOT`). `src/build.gradle` is a stale duplicate (Loom `1.11-SNAPSHOT`) that Gradle ignores; edit the root file.

## Architecture

- `BountyHighlighter` — the `ClientModInitializer` entrypoint. On `ScreenEvents.AFTER_INIT` it recognises the bounty screen by title (contains `"bount"`, case-insensitive) and registers a middle-click handler that copies the hovered head's player name to the clipboard. Names are extracted from the head item's display name with a username regex, skipping words in the `STOP` set.
- `mixin/HandledScreenAccessor` — accessor/invoker mixin exposing `HandledScreen`'s private `x`, `y` and `getSlotAt`. Mixin members use the `bh$` prefix. New mixins must be added to `bountyhighlighter.mixins.json` under `"client"`.
- `BountyAgeTracker` and `OnlineStatusTracker` — **pure Java, no Minecraft imports**, deliberately so they can be unit-tested without the game. Keep game-API code out of them.
  - `BountyAgeTracker`: "age" means time since *this client* first saw an entry (the server gives no creation time). Entries seen during the first bounty-GUI session after joining are marked baseline → `Band.UNKNOWN` instead of a fake green. An amount increase resets the age; entries unseen for `forgetAfterMs` are pruned. Bands: green < 5 min, yellow < 10, orange < 20, red beyond.
  - `OnlineStatusTracker`: ONLINE/OFFLINE from tab-list names; reports UNKNOWN when the tab list has fewer than 2 names (assumed hidden by the server).

**Current state:** the two trackers are not yet wired into `BountyHighlighter` — only middle-click copy is live. The README's slot-tinting feature (and its band ranges, which omit orange) describes intended behaviour; rendering slot overlays and feeding `observe`/`update`/`onScreenOpened`/`onScreenClosed` still need to be hooked up.
