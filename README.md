# Habit Tracker

A Flutter-based mobile application for tracking daily habits with progress tracking, streak counting, and optional reminders.

## Features

- ✅ Create and manage daily habits
- 🔥 Track streaks and completion rates
- 📊 View progress with calendar and charts
- 🔔 Set reminder notifications
- 🌓 Light/Dark theme support
- 💾 Local SQLite database storage

## Getting Started

### Prerequisites

- Flutter SDK ^3.9.0
- Dart SDK ^3.9.0

### Installation

1. Clone the repository
2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
├── providers/                # State management (Provider)
├── screens/                  # UI screens
├── widgets/                  # Reusable widgets
├── database/                 # SQLite database helper
└── utils/                    # Utility functions
```

## Dependencies

- `provider` - State management
- `sqflite` - Local database
- `flutter_local_notifications` - Reminders
- `table_calendar` - Calendar views
- `shared_preferences` - Theme persistence

## Platform Support

- ✅ Android
- ✅ iOS

## License

This project is open source and available for personal use.
