# UI Refactor Part One: Mapping Current Behavior

## Objective
Complete **Milestone 0** by documenting the existing behavior of Finamp's UI without making any code changes. This step ensures a clear understanding of the current architecture before implementing incremental changes.

---

## Steps to Complete Milestone 0

### 1. **Identify Key Behavior**
Answer the following questions by inspecting the listed files and using `rg` to trace symbol definitions:

- **Which named route opens `MusicScreen`?**  
  Search for route definitions in `lib/main.dart` or `lib/screens/music_screen.dart`.

- **Which destinations are currently tabs, and how does the user reorder/hide them?**  
  Inspect `lib/screens/music_screen.dart` and `lib/components/HomeScreen/finamp_music_screen_header.dart` for tab controllers and settings logic.

- **Where is the mini player built, and which action opens `PlayerScreen`?**  
  Check `lib/components/now_playing_bar.dart` and `lib/components/PlayerScreen/player_split_screen_scaffold.dart`.

- **What width/height conditions enable the split player?**  
  Look for layout logic in `lib/components/PlayerScreen/player_split_screen_scaffold.dart`.

- **Which existing menu opens settings, downloads, and server/account actions?**  
  Search for drawer/menu implementations in `lib/screens/music_screen.dart` or `lib/main.dart`.

---

### 2. **Files to Inspect**
Focus on these files and their dependencies:

- `lib/screens/music_screen.dart`  
- `lib/components/HomeScreen/finamp_music_screen_header.dart`  
- `lib/components/now_playing_bar.dart`  
- `lib/components/PlayerScreen/player_split_screen_scaffold.dart`  
- `lib/main.dart`  
- `lib/models/finamp_models.dart` (read-only)

Use `rg` to trace callbacks, providers, and route definitions as needed.

---

### 3. **Search Commands**
Use the following `rg` commands from the project root:

```powershell
# Find route definitions
rg -n "MusicScreen|routeName" lib

# Find tab controls and settings logic
rg -n "TabController|tabOrder|show/hide" lib/screens lib/components

# Find mini player and PlayerScreen triggers
rg -n "NowPlayingBar|PlayerScreen" lib/components

# Find split player layout conditions
rg -n "splitScreen|resize|desktop" lib/components/PlayerScreen

# Find menu/drawer actions
rg -n "Settings|Downloads|Account" lib/screens
```

---

### 4. **Document Findings**
Create a brief summary of your findings in a file (e.g., `UI_REFACtor_0_notes.md`) using shell access tool rather than the write file tool to guide subsequent milestones. Example:

## Milestone 0 Summary

- **MusicScreen Route**: Defined via `MusicScreen.routeName` in `lib/main.dart` (likely mapped to `'/music'` based on standard Flutter routing conventions).
- **Tabs**: Tabs are managed via `TabController` in `lib/screens/music_screen.dart`, with visibility/order controlled by `finampSettingsProvider.tabOrder` and `showTabs(e)` logic. Reordering appears disabled by default.
- **Mini Player**: Built in `lib/components/now_playing_bar.dart`; tapping the bar triggers `openPlayerScreen()` to navigate to `PlayerScreen`.
- **Split Player**: Enabled when screen width ≥ 800px and height ≥ 500px (logic in `lib/components/PlayerScreen/player_split_screen_scaffold.dart`).
- **Menu Actions**: Settings, downloads, and account actions are accessible via the `MusicScreenDrawer` in `lib/screens/music_screen.dart`.


---

## Next Steps
Proceed to **Milestone 1** after confirming all current behavior is documented. This will involve improving the main shell (`lib/screens/music_screen.dart`) with Spotify-inspired navigation while preserving existing functionality.
