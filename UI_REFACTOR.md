# Finamp UI Refactor Plan

## Product direction

Make Finamp feel like a focused music library and player. The primary UI has exactly two destinations: **Home** and **Search**. Home is a single vertically scrollable list of library entries: individual playlists, an **All Songs** entry, and albums. Sort these entries by recency of use, with the most recently used first. Do not show dashboard widgets, configurable sections, quick-action tiles, banners, or other decorative content on Home. Search is a separate page/destination. At the bottom of the app, place the compact music player above a two-button Home/Search navigation bar.

Keep Finamp branding and Jellyfin as the source. Reuse existing playlist, all-tracks, album, search, queue, and playback behavior. Do not add Spotify services, assets, names, APIs, or mock content. “Recency of use” must be backed by a real existing timestamp/provider for each entry type. During implementation, trace whether such timestamps exist for playlists, All Songs, and albums. If one type has no meaningful recency source, stop and report that gap; do not fake recency using list order or invent persistent fields in a UI milestone.

The change is incremental. Implement one milestone at a time, review the complete diff after each, and do not start a later milestone until the current one is complete. This plan explicitly changes the previous assumption that Home's configurable section system must remain the source of truth for the Home presentation.

## Code map established so far

- `lib/screens/music_screen.dart` owns the `/music` route shell, the `TabController`, enabled tab order, tab content, drawer, and `NowPlayingBar`.
- `lib/components/HomeScreen/finamp_music_screen_header.dart` renders the current top header and `TabBar`.
- `lib/components/HomeScreen/home_screen_content.dart` renders the configurable Home dashboard. It reads `finampSettingsProvider.homeScreenConfiguration`, displays `QuickActionConfig` buttons, and builds configured `HomeScreenSectionConfiguration` sections.
- `lib/components/HomeScreen/quick_action_editor.dart` and `home_section_editor.dart` edit those persisted Home configuration values.
- `lib/models/finamp_models.dart` defines serialized Home configuration and related Hive models. Do not change these models as part of a presentation-only milestone.
- `lib/services/quick_actions_service.dart` implements existing quick action behavior. Reuse its handlers only when a replacement UI actually exposes the same actions.
- The MusicScreen drawer remains the route to Downloads, Settings, and server/account actions.

Before implementation, re-check symbols and call sites; this map is a starting point, not a substitute for reading current code.

## Rules for all milestones

1. Check `git status` and inspect the diff before editing. Preserve unrelated and user-authored changes.
2. Do not edit `PROJECT_ARCHITECTURE.md`.
3. Keep changes scoped to the listed files for the active milestone. Do not change playback services, Jellyfin API behavior, database/Hive/Isar fields, migrations, generated files, dependencies, or platform folders for visual work.
4. Preserve existing providers, item identity, ordering, pagination, refresh, navigation callbacks, and playback/download actions unless this plan explicitly replaces a Home-only configuration affordance.
5. Do not create duplicate playback or library state in widget fields. Do not add mock data.
6. Use existing localized strings and theme colors. If a necessary label has no localization, stop and identify the exact missing string and existing localization workflow; do not hand-edit generated files.
7. Keep routes and non-Home destinations working. Do not remove the drawer before its Downloads, Settings, and server/account actions have a visible replacement.
8. Do not run tests unless requested. Format changed Dart files. `flutter analyze` may be run when available and its exact result reported.

## Milestone 0 — Confirm behavior and persistence boundaries

No code edits. Read the relevant current code and update `UI_REFACTOR_0_notes.md` with verified answers:

- Route name and owner for `MusicScreen`.
- Which `ContentType` destinations are tabs; where order and visibility are read/written.
- Home rendering entry point and the exact provider/model fields that currently drive sections and quick actions.
- Whether Home configuration is persisted, its defaults, and all editors/callers that mutate it.
- How each current Home section obtains data and which existing item widgets/actions it uses.
- Where Downloads, Settings, and server/account actions are exposed.
- How `NowPlayingBar` opens the player and how wide-window split-player behavior is selected.

Use `rg` to trace definitions and callers. Do not assume a behavior from a filename. Record unresolved questions instead of guessing. This milestone is the baseline for safe UI removal: persisted Home settings must remain readable and intact even when the new Home UI stops displaying them.

## Milestone 1 — Two-destination shell and bottom navigation

Primary file: `lib/screens/music_screen.dart`. Edit `lib/components/HomeScreen/finamp_music_screen_header.dart` only if necessary.

1. Replace the user-facing destination selection in the main shell with exactly two localized destinations: Home and Search. The bottom area order is compact player first, then the two-button navigation bar below it.
2. Home and Search selection must show their corresponding content within the existing `/music` shell and must not create a second player/navigation stack. Preserve the player route and existing compact-player callback.
3. Trace the existing `TabController`, `sortedTabs`, `ContentType.home`, search implementation, route arguments, and `singleTabConfig` callers before changing navigation. Preserve library tab content and direct/single-tab route behavior for callers outside the two main destinations.
4. Keep Downloads, Settings, and server/account actions reachable through the existing drawer/menu. The new two-button bar does not replace those actions.
5. Search button opens the existing search experience and preserves query, back, and keyboard behavior where currently supported. Do not build a new search backend or duplicate search state.
6. Do not persist Home/Search as new enums or settings. Use the smallest UI state compatible with current route/tab ownership. Avoid altering gesture behavior unless required to make the two buttons work.
7. Verify that Home/Search labels are localized and the bar is shown only for the main shell, not misleadingly on single-section routes.

Review every destination and drawer action in the diff. Do not alter Home's data/configuration model here.

## Milestone 2 — Compact player presentation

Primary file: `lib/components/now_playing_bar.dart`.

1. Preserve current title, artist, artwork, progress, and playback providers/streams.
2. Preserve play/pause, tap-to-open-player, semantics, and all current actions.
3. Adjust spacing, sizing, and surfaces to fit the revised shell. Account for safe areas and ensure the bar does not obscure navigation or content.
4. Inspect existing playing, paused, and no-current-track branches. Do not add playback state or gestures.

## Milestone 3 — Replace configurable Home dashboard with one library page

Primary file: `lib/components/HomeScreen/home_screen_content.dart`. Add a small Home-specific presentation component only if it reduces complexity; do not refactor general library widgets in this milestone.

### Desired Home structure

Replace the assembled dashboard with one scrollable list. The first row is always **All Songs** and opens the existing Tracks tab, which defaults to alphabetical (`SortBy.sortName`, ascending). Below it, show individual playlists sorted alphabetically as the temporary fallback, followed by albums sorted by last played (most recent first). Do not merge unlike item types into a claimed global recency order. Do not add quick actions, section headers that create dashboard groups, recommendations, favorites widgets, recently added widgets, banners, or other Home modules. Use existing item widgets/routes/actions where their item types fit; add a small Home-specific row widget only if existing components cannot render these mixed row types cleanly.

This is an intentional replacement of the old Home widget system. The owner has authorized scrapping saved Home configuration, its editors, quick actions, and customizable sections. Remove the obsolete Home-only UI and mutation paths rather than preserving them as reachable settings. Keep serialized model fields temporarily if removing them would require generated/schema migration work; stop before changing generated code or migrations and report that cleanup separately. Do not clear or migrate saved values unless a safe existing settings migration mechanism is identified.

### Required code steps

1. Read the complete `HomeScreenContent` build method and all direct section builders in `home_screen_content.dart`. Trace `MusicScreenTabView`, item wrappers, section headers, quick action buttons, and each provider/action used by a rendered section.
2. Use the existing Tracks destination for All Songs; do not create a playlist object. Use alphabetical ascending ordering for playlists as the agreed temporary fallback. For albums, use Jellyfin `userData.lastPlayedDate` through the existing `SortBy.datePlayed` query/provider path, descending. Items with no last-played date should follow dated albums according to existing provider behavior.
3. Replace the dynamic loop over `homeScreenConfiguration.sections` and configurable quick-action strip with the fixed library list.
4. Remove Home-only edit affordances and disconnect/remove obsolete Home configuration editors/settings routes when they are used only by the discarded widget system. Preserve unrelated settings and avoid broad model/generated-file cleanup in this milestone.
5. Existing installations with any prior Home configuration must render the new list without relying on those values. Leave obsolete stored values inert unless a safe migration is in scope and generated workflows are understood.
6. Keep `RefreshIndicator`/refresh callbacks, loading/error/empty states, item actions, and navigation behavior for the unified list. Each row must open/play the corresponding existing playlist, All Songs view, or album using current callbacks.
7. Use existing localized labels. Do not introduce text such as “Your Library” in source unless an existing localization key supplies it.
8. Keep `MusicScreen`'s `singleTabConfig` behavior intact. A single configured section opened from another surface must continue rendering that section through its existing path; only the normal Home destination should use the new unified page. If the current component conflates these cases, add an explicit presentation branch keyed by its existing `singleTabConfig`/configuration argument rather than changing routes or saved data.

### Milestone 3 review checklist

- Confirm the normal Home destination no longer loops through saved configurable sections or renders the quick-action dashboard.
- Confirm one-off/single-section MusicScreen uses still work.
- Confirm the Home list contains only playlist rows, one All Songs row, and album rows, all merged and sorted by real recency.
- Confirm refresh, loading, empty, and error states remain present.
- Confirm saved Home configuration is neither rewritten nor deleted.
- Inspect narrow layouts, long names, and missing artwork in reused widgets.

If a fixed group requires a new API/provider or changing persisted settings, stop and report the smallest missing decision. Do not silently approximate data or erase configuration.

## Milestone 4 — Restyle library item cards and rows

Do this only after the unified Home page is stable. Start with `lib/components/MusicScreen/item_card.dart`, `item_collection_list_tile.dart`, and `artist_item_list_tile.dart`; update one component/caller at a time.

1. Preserve item providers, ordering, pagination, refresh, route callbacks, favorite/download/play actions, and menu actions.
2. Adjust visual hierarchy, spacing, image sizing, and typography using theme colors and existing artwork widgets.
3. Check long titles, missing artwork, narrow widths, and text scaling.
4. Avoid changing data models or the behavior shared by callers unless the change is presentation-only and all callers are reviewed.

## Milestone 5 — Album, artist, and downloads surfaces

Handle each surface as a separate patch, in this order:

1. Album: `lib/components/AlbumScreen/album_screen_content.dart` and `track_list_tile.dart`.
2. Artist: `lib/components/ArtistScreen/artist_screen_content.dart`.
3. Downloads: `lib/screens/downloads_screen.dart` and the specific components under `lib/components/DownloadsScreen/`.

For each surface, first map providers, loading/error/empty states, sort/filter, pagination, refresh, and callbacks. Change presentation only and keep all current actions reachable. Do not combine all three surfaces in one edit.

## Milestone 6 — Full player, only after shell stability

Start with `lib/screens/player_screen.dart` and inspect relevant controls under `lib/components/PlayerScreen/` before edits.

1. Keep queue/audio-service providers and callbacks.
2. Keep play/pause, previous/next, seek, shuffle/repeat, queue, lyrics, output route, sleep timer, and other current controls.
3. Preserve queue restore/error states, split-screen behavior, and swipe/back behavior.
4. Do not rewrite `player_split_screen_scaffold.dart`'s navigation/resizing logic unless a demonstrated visual regression requires a narrowly scoped fix.
5. Ensure controls remain reachable on small screens and under text scaling.

## Milestone 7 — Final review

1. Inspect `git status` and the complete diff; remove accidental unrelated changes without disturbing user edits.
2. Run `dart format` only on changed Dart files.
3. Run `flutter analyze` if Flutter is available. Report exact command and result; do not claim unrun checks.
4. Do not add or run tests unless asked.
5. Summarize changed files, completed milestones, checks, and deferred work. Never describe an incomplete milestone as complete.

## Stop conditions

Stop the active milestone and report the exact file/symbol and smallest decision needed if:

- A code change requires a schema/serialized-field change, migration, generated file, API, playback service, or dependency change.
- A provider/action's behavior is unclear or critical behavior would be lost.
- A required localized label has no known localization workflow.
- A single-section route cannot be distinguished safely from the normal Home presentation.
- A fixed Home group has no existing source and would require guessed/mock data.

## Definition of done

Finamp has a cohesive, library-first Home page rather than a configurable dashboard, while existing Jellyfin content, saved configuration data, library tabs, downloads, queue, lyrics, player controls, settings, and platform behavior remain intact. Complete this through the milestones above and report what actually changed.
