# Salatify – UI/UX Design Notes

## Design direction: modern & minimal

- **Primary palette**: Teal (#0D7377) for primary actions and highlights; gold/amber (#D4A853) for accents.
- **Typography**: System font for UI; add **Amiri** (or similar) for Arabic text when assets are available.
- **Cards**: Rounded (16px), subtle elevation, clear hierarchy (current prayer emphasized).

## Screens

### Home
- **App bar**: Title "Salatify".
- **Countdown card**: Next prayer name + time + live countdown (HH:MM:SS). Prominent.
- **Prayer timetable card**: List of 5 prayers with times; current prayer in primary color and bold.
- **Daily Adhkar**: One card linking to Adhkar screen.

### Qibla
- **Compass**: Circular rose (N/E/S/W labels). Red needle rotates so it points to Qibla when the user aligns the device.
- **Angle**: Display "X° from North" below.
- **Copy**: Short instruction: "Point the red needle toward Kaaba."

### Adhkar
- **Categories**: Morning, Evening, After Prayer, Sleep, Wake Up (from JSON).
- **Dhikr card**:
  - Arabic text (centered, large).
  - Optional translation below.
  - Remaining count: "N / Total" (e.g. "33 / 33"). When 0, show "Done".
  - "Tap to count" hint. Tap decrements until 0.

### Quran
- Placeholder: list of Surahs; tap to read verses; bookmark support (to be implemented).

### Tasbeeh
- Placeholder: single digital counter (e.g. SubhanAllah / Alhamdulillah / Allahu Akbar) with +1 on tap and reset.

### Settings
- List: Athan notifications (per prayer), calculation method, language (AR/EN), dark mode toggle.

## Navigation
- **Bottom nav**: 5 items – Home, Qibla, Quran, Tasbeeh, Settings. Material 3 `NavigationBar`.
- **Adhkar**: Reached from Home via "Daily Adhkar" card (push to AdhkarScreen).

## Dark mode
- `ThemeMode.system` with `AppTheme.light` and `AppTheme.dark`; surface and text colors from `AppColors`.

## Localization (future)
- Use `flutter_localizations` and AR/EN arb files; app title and labels in both languages.
