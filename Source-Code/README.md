# CaregiverCare (Flutter)

CaregiverCare is a Flutter support app for family caregivers of elderly or ill relatives. It helps caregivers plan respite breaks, share caregiving tasks, reflect on wellbeing with a non-diagnostic self-check, take short relaxation breaks, and connect through a supportive local community feed.

## Features

- **Welcome & onboarding**: Calm welcome screen with CaregiverCare branding and local demo sign-in.
- **Dashboard (Home)**: Personalized greeting, today's caregiving activities, upcoming respite session, quick relaxation access, and wellbeing summary.
- **Respite scheduling**: Add/edit/delete respite breaks with date, start/end time, break type, notes, and local reminder preferences (enable/disable and reminder timing).
- **Burnout self-check (non-diagnostic)**: Simple multiple-choice wellbeing reflection with progress indicator, supportive result categories, suggestions, and local history.
- **Relaxation exercises**: Guided breathing with visual animation (start/pause/stop), mindfulness/positive reflection/short break activities, and a customizable relaxation timer.
- **Caregiving task sharing**: Create tasks with title, description, date, priority, assignee, and status (Pending / In Progress / Completed), plus a shared caregiving overview.
- **Community forum**: Category-based supportive posts, comments, and supportive reactions with respectful-use guidance.
- **Profile & settings**: Editable display name, theme selection (light/dark/system), notification preferences, and privacy/data controls.
- **Offline local storage**: Data is stored locally on device using `shared_preferences` (no cloud backend required).

## Tech Stack

- Flutter (Material 3)
- Dart
- `provider` for state management
- `shared_preferences` for local persistence
- `flutter_local_notifications` + `timezone` for local reminders
- `intl` for date/time formatting

## Project Structure (key paths)

- `lib/main.dart` - app entry point
- `lib/theme/` - app theme
- `lib/models/` - data models
- `lib/state/` - app state (Provider/ChangeNotifier)
- `lib/repositories/` - local storage/auth repositories
- `lib/services/` - notification service
- `lib/screens/` - UI screens
- `lib/widgets/` - shared widgets
- `test/` - widget/unit tests

## Setup & Run

From this folder (`Source-Code`):

```powershell
flutter pub get
flutter run
```

To run on Chrome (web):

```powershell
flutter run -d chrome --web-port=8080
```

## Build Android APK (release)

```powershell
flutter build apk --release
```

The generated APK is typically at:

- `build/app/outputs/flutter-apk/app-release.apk`

(For this workspace, the release APK is also copied to `../apk/CaregiverCare-release.apk` when prepared for delivery.)

## Quality Checks

```powershell
flutter analyze
flutter test
```

## Privacy Note

CaregiverCare stores data locally on the device in this demo build. The wellbeing self-check is a gentle reflection tool only and is **not** a medical diagnosis or clinical assessment.
