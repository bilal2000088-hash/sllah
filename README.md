# Salatify

A professional **Prayer Times** and Islamic companion app built with **Flutter**, for Android and iOS.

## Features

- **Prayer times** – GPS-based location, 5 daily prayers (Fajr, Dhuhr, Asr, Maghrib, Isha) using Islamic calculation methods
- **Athan notifications** – Local notifications at prayer time (implementation ready; schedule from prayer times)
- **Qibla compass** – Real-time direction to Kaaba using device sensors
- **Daily Adhkar** – Morning, Evening, After Prayer, Sleep, Wake Up; each with Arabic, translation, and tap-to-count
- **Navigation** – Home, Qibla, Quran, Tasbeeh, Settings (Quran & Tasbeeh placeholders for now)

## Tech stack

- **Flutter** (latest stable)
- **State management**: Riverpod
- **Architecture**: Clean Architecture (domain / data / presentation)
- **Prayer times**: `adhan_dart`
- **Location**: `geolocator`
- **Notifications**: `flutter_local_notifications`
- **Compass**: `flutter_compass`
- **Local storage**: Hive (ready; currently in-memory cache for prayer location)

## Project structure

See [docs/FOLDER_STRUCTURE.md](docs/FOLDER_STRUCTURE.md) and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Getting started

1. **Clone and install**
   ```bash
   cd sllah
   flutter pub get
   ```

2. **Run**
   ```bash
   flutter run
   ```

3. **Android**
   - Ensure `AndroidManifest.xml` has location and notification permissions.
   - For Google Maps (mosque finder): add your API key in `AndroidManifest` and build config.

4. **iOS**
   - Add location usage descriptions in `Info.plist`.
   - For notifications: enable capabilities as needed.

## Docs

- [Architecture](docs/ARCHITECTURE.md)
- [Folder structure](docs/FOLDER_STRUCTURE.md)
- [Packages](docs/PACKAGES.md)
- [UI design notes](docs/UI_DESIGN.md)

## Adhkar data

JSON files under `assets/data/adhkar/` define categories and dhikr (Arabic, translation, repeat count). Add or edit these to extend content. Fallback built-in adhkar are used if an asset is missing.

## License

Private / as per your project license.
