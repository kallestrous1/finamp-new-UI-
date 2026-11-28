### **Finamp Flutter Project Architecture Reference**

#### **1. Application Entry Point and Initialization**
- **Entry Point**: `lib/main.dart` initializes the app, sets up `AudioService` for playback, and integrates Hive for local storage.
- **Initialization**: Uses `MaterialApp` with navigation handled via `Navigator` widgets in the `screens` directory.

#### **2. Navigation and Screen Structure**
- **Navigation**: Managed via `Navigator` widgets in individual screen files (e.g., `accessibility_settings_screen.dart` in `lib/screens/`).
- **Routes**: Likely defined inline in `main.dart` or through dynamic navigation.

#### **3. State Management**
- **Providers**: Uses `Provider`/`Riverpod` via `theme_provider.dart` and `jellyfin_api_helper.dart` in `lib/services/`.
- **Data Models**: Defined in `lib/models/jellyfin_models.dart` (e.g., `UserDto`, `BaseItemDto`).

#### **4. Jellyfin API Integration**
- **Service Files**: `lib/services/jellyfin_api.dart` and `lib/services/jellyfin_api_helper.dart` handle API calls.
- **Models**: Use `lib/models/jellyfin_models.dart` for data parsing (e.g., `getItems`, `getPlaybackInfo`).

#### **5. Audio Playback and Background Services**
- **Core Files**: `lib/services/audio_service_helper.dart` and `lib/services/music_player_background_task.dart`.
- **Packages**: Uses `audio_service` for playback and `background_downloader` for background tasks.

#### **6. Offline Downloads and Local Persistence**
- **Download Management**: `lib/services/downloads_service.dart` and `lib/services/downloads_service_backend.dart`.
- **Storage**: Uses **Isar** (via `isarDatabaseName`) for local storage, with download statuses tracked in `lib/models/`.

#### **7. Main UI Component Locations**
- **Widgets**: Reusable components in `lib/components/` (e.g., `cta_medium.dart`).
- **Screens**: Individual UI files in `lib/screens/` (e.g., `album_settings_screen.dart`).
- **Themes**: Managed by `lib/services/theme_provider.dart` and `lib/services/theme_provider.g.dart`.
