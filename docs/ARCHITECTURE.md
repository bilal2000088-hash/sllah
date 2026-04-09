# Salatify – Architecture

## Overview

Salatify follows **Clean Architecture** with **Riverpod** for state management. The app is organized in layers: **Domain** (entities, use cases), **Data** (repositories impl, data sources), and **Presentation** (screens, widgets, providers).

## Layers

```
┌─────────────────────────────────────────────────────────────┐
│                    PRESENTATION                              │
│  Screens • Widgets • Riverpod Providers • Controllers        │
└───────────────────────────┬─────────────────────────────────┘
                             │
┌────────────────────────────▼─────────────────────────────────┐
│                      DOMAIN                                   │
│  Entities • Use Cases (Repository Interfaces)                 │
└────────────────────────────┬─────────────────────────────────┘
                             │
┌────────────────────────────▼─────────────────────────────────┐
│                       DATA                                    │
│  Repository Implementations • Data Sources • DTOs • Hive      │
└─────────────────────────────────────────────────────────────┘
```

### Domain

- **Entities**: PrayerTime, Prayer, Location, Qibla, Dhikr, etc.
- **Repositories (interfaces)**: PrayerTimesRepository, LocationRepository, SettingsRepository, AdhkarRepository, etc.
- No Flutter or external package imports (pure Dart).

### Data

- **Repositories**: Implement domain interfaces.
- **Data sources**: Remote (API), Local (Hive, SharedPreferences).
- **DTOs / Mappers**: Map from/to entities.

### Presentation

- **Providers**: Riverpod (AsyncValue, StateNotifier where needed).
- **Screens**: One per feature (Home, Qibla, Quran, Tasbeeh, Adhkar, Settings).
- **Widgets**: Reusable UI (PrayerCard, DhikrCard, CompassRose, etc.).

## Feature Modules

| Feature           | Domain                    | Data                         | Presentation                    |
|-------------------|---------------------------|------------------------------|---------------------------------|
| Prayer Times      | PrayerTime, Prayer        | PrayerTimesRepositoryImpl    | home_screen, prayer_provider    |
| Notifications     | AthanSettings             | NotificationsRepositoryImpl  | settings, notification_provider |
| Qibla             | QiblaDirection            | (computed from location)     | qibla_screen, compass           |
| Mosque Finder     | Mosque                    | MosquesRepositoryImpl (API)  | map_screen                      |
| Islamic Calendar  | HijriDate, IslamicEvent   | CalendarRepositoryImpl       | calendar_screen                 |
| Quran             | Surah, Verse, Bookmark    | QuranRepositoryImpl, Hive    | quran_screen                    |
| Tasbeeh           | Counter state             | Hive                         | tasbeeh_screen                  |
| Adhkar            | Dhikr, DhikrCategory      | AdhkarRepositoryImpl, Hive   | adhkar_screen, DhikrCard        |
| Settings          | AppSettings, Calculation  | SettingsRepositoryImpl       | settings_screen                 |

## State Management (Riverpod)

- **FutureProvider**: One-off async (e.g. load prayer times for today).
- **StreamProvider**: Location stream, compass stream.
- **StateNotifierProvider**: Settings, notification toggles, counter state.
- **Provider**: Pure values (calculation method, theme mode).

## Key Flows

1. **Prayer times**: Get location → Coordinates → adhan_dart PrayerTimes → cache in Hive → notify.
2. **Athan**: Schedule flutter_local_notifications from prayer times; play sound via audioplayers.
3. **Qibla**: Geolocator position → Qibla.qibla(coordinates) → compass heading from sensors_plus → angle difference.
4. **Adhkar**: Load categories/adhkar from JSON + Hive (progress); tap decrements count; optional audio.

## Offline & Performance

- Prayer times: Calculated locally with adhan_dart (offline-first).
- Last coordinates and calculation params stored in Hive; use when GPS unavailable.
- Mosque data: Cached; refresh when online.
- Quran: Local assets + Hive for bookmarks.
