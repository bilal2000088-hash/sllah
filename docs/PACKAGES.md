# Salatify – Required Packages

| Package | Version | Purpose |
|--------|---------|--------|
| **flutter_riverpod** | ^2.6.1 | State management |
| **riverpod_annotation** | ^2.6.1 | Code generation for Riverpod |
| **equatable** | ^2.0.5 | Value equality for entities |
| **adhan_dart** | ^1.2.0 | Prayer times & Qibla calculation |
| **timezone** | ^0.9.4 | Timezone for prayer times & notifications |
| **geolocator** | ^13.0.2 | GPS location |
| **geocoding** | ^3.0.0 | Reverse geocoding (optional) |
| **hive** / **hive_flutter** | ^2.2.3 / ^1.1.0 | Local DB (settings, bookmarks, cache) |
| **path_provider** | ^2.1.5 | App directories for Hive |
| **flutter_local_notifications** | ^18.0.1 | Athan notifications |
| **google_maps_flutter** | ^2.10.0 | Mosque finder map |
| **flutter_compass** | ^0.9.0 | Compass for Qibla (or sensors_plus) |
| **sensors_plus** | ^6.0.2 | Magnetometer for compass |
| **intl** | ^0.19.0 | Date/time formatting, i18n |
| **flutter_localizations** | SDK | Localization (AR/EN) |
| **permission_handler** | ^11.3.1 | Location & notification permissions |
| **audioplayers** | ^6.0.0 | Athan & Adhkar audio |
| **cached_network_image** | ^3.4.1 | Mosque images (optional) |
| **flutter_svg** | ^2.0.10+1 | SVG icons |
| **uuid** | ^4.5.1 | IDs for bookmarks |
| **shared_preferences** | ^2.3.3 | Simple key-value (optional overlay) |

## Dev

| Package | Purpose |
|--------|--------|
| **riverpod_generator** | Generate providers |
| **build_runner** | Code generation |
| **hive_generator** | Hive adapters |

## Platform Config

- **Android**: `AndroidManifest.xml` – location, notification, internet, Google Maps API key.
- **iOS**: `Info.plist` – location usage descriptions, background modes if needed.
- **Google Maps**: Put API key in Android/iOS config and optionally in env.
