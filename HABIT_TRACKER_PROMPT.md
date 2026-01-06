# Habit Tracker App - Complete Recreation Prompt

## Project Overview
Create a Flutter-based Habit Tracker mobile application that allows users to create, track, and monitor their daily habits with progress tracking, streak counting, and optional reminders.

## Technology Stack
- **Framework**: Flutter (Dart SDK ^3.9.0)
- **State Management**: Provider (^6.1.2)
- **Database**: SQLite (sqflite) for local storage
- **Notifications**: flutter_local_notifications for reminders
- **UI**: Material Design 3 with custom theming
- **Platforms**: Android, iOS (with platform-specific configurations)

## Project Structure

```
habit_tracker/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   ├── habit_model.dart
│   │   └── habit_completion.dart
│   ├── providers/
│   │   ├── habit_provider.dart
│   │   ├── theme_provider.dart
│   │   └── notification_provider.dart
│   ├── screens/
│   │   ├── splash_screen.dart
│   │   ├── home_screen.dart
│   │   ├── add_habit_screen.dart
│   │   ├── edit_habit_screen.dart
│   │   ├── progress_screen.dart
│   │   └── settings_screen.dart
│   ├── widgets/
│   │   ├── habit_card.dart
│   │   ├── progress_chart.dart
│   │   └── streak_indicator.dart
│   ├── database/
│   │   └── habit_database.dart
│   └── utils/
│       ├── date_utils.dart
│       └── notification_helper.dart
├── assets/
│   └── (icons, images if needed)
├── android/
│   └── (Android configuration)
├── ios/
│   └── (iOS configuration)
├── pubspec.yaml
└── README.md
```

## Dependencies (pubspec.yaml)

```yaml
name: habit_tracker
description: A Flutter app for tracking daily habits with progress and streaks
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: ^3.9.0

dependencies:
  flutter:
    sdk: flutter
  cupertino_icons: ^1.0.8
  provider: ^6.1.2
  sqflite: ^2.3.0
  path_provider: ^2.1.1
  intl: ^0.19.0
  flutter_local_notifications: ^16.3.0
  shared_preferences: ^2.2.2
  table_calendar: ^3.0.9

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0

flutter:
  uses-material-design: true
```

## Database Schema

### Habits Table
- `id` (INTEGER PRIMARY KEY)
- `name` (TEXT NOT NULL)
- `frequency` (TEXT) - 'daily' or comma-separated days (e.g., 'monday,wednesday,friday')
- `reminder_time` (TEXT) - Time in HH:mm format or NULL
- `created_at` (TEXT) - ISO 8601 datetime
- `color` (TEXT) - Hex color code for habit card

### Habit Completions Table
- `id` (INTEGER PRIMARY KEY)
- `habit_id` (INTEGER NOT NULL, FOREIGN KEY)
- `date` (TEXT NOT NULL) - Date in YYYY-MM-DD format
- `completed` (INTEGER) - 1 for completed, 0 for not done
- `created_at` (TEXT) - ISO 8601 datetime

## Implementation Details

### 1. App Launch & Splash Screen

**File**: `lib/screens/splash_screen.dart`
- Display app logo/name
- Initialize database
- Load user preferences (theme, settings)
- Navigate to HomeScreen after 2-3 seconds
- Use `Future.delayed` with `Navigator.pushReplacement`

### 2. Home Screen

**File**: `lib/screens/home_screen.dart`
- Display list of all habits using `ListView.builder` or `ListView.separated`
- Each habit shows:
  - Habit name
  - Today's completion status (checkmark icon or empty circle)
  - Current streak count (🔥 X days)
  - Progress indicator (e.g., "5/7 days this week")
- FloatingActionButton (➕) to add new habit
- Swipe actions on habit cards:
  - Swipe left: Edit habit
  - Swipe right: Delete habit (with confirmation dialog)
- Pull-to-refresh functionality
- Empty state when no habits exist with "Add your first habit" message

**State Management**: Use `HabitProvider` to fetch habits from database

### 3. Add New Habit Screen

**File**: `lib/screens/add_habit_screen.dart`
- Form with fields:
  - **Habit Name**: TextField with validation
  - **Frequency**: 
    - Radio buttons or SegmentedButton for "Daily" vs "Specific Days"
    - If "Specific Days", show checkboxes for each day (Mon-Sun)
  - **Reminder Time**: 
    - Switch to enable/disable
    - TimePicker when enabled
  - **Color**: Color picker or predefined color options
- "Save" button that:
  - Validates input
  - Saves to database via `HabitProvider`
  - Schedules notification if reminder is enabled
  - Navigates back to HomeScreen
- Cancel button to go back without saving

### 4. Edit Habit Screen

**File**: `lib/screens/edit_habit_screen.dart`
- Similar to Add Habit Screen but pre-populated with existing data
- Update button instead of Save
- Delete button at bottom (with confirmation)
- Updates database and notifications on save

### 5. Daily Tracking

**Implementation**: In `home_screen.dart` or `habit_card.dart`
- Tap on habit card to toggle completion for today
- Visual feedback:
  - Checkmark animation when completed
  - Update streak count immediately
  - Update progress indicators
- If habit has specific days and today is not one of them, show message "This habit is not scheduled for today"
- Store completion in `habit_completions` table with today's date

**Streak Calculation Logic**:
- Count consecutive days from today backwards
- Only count days where habit was scheduled (based on frequency)
- Reset streak if a scheduled day is missed

### 6. Progress Tracking Screen

**File**: `lib/screens/progress_screen.dart`
- TabBar with tabs: "Today", "Week", "Month"
- **Today Tab**:
  - List of habits with today's status
  - Overall completion percentage
- **Week Tab**:
  - Calendar view (using `table_calendar` package)
  - Shows completion status for each day
  - Weekly statistics (total completions, completion rate)
- **Month Tab**:
  - Monthly calendar view
  - Monthly statistics
  - Progress charts (using `fl_chart` or similar)
- **Streak History**:
  - List showing current streak for each habit
  - Longest streak record
  - Streak calendar visualization

### 7. Notifications

**File**: `lib/utils/notification_helper.dart`
- Use `flutter_local_notifications` package
- Schedule notifications based on habit reminder times
- Notification payload includes habit name
- Tapping notification opens app to home screen
- Handle notification permissions (request on first use)
- Cancel/reschedule notifications when habit is edited/deleted

**File**: `lib/providers/notification_provider.dart`
- Manage notification scheduling
- Update notifications when habits change

### 8. Settings Screen

**File**: `lib/screens/settings_screen.dart`
- **Theme Toggle**: 
  - Switch between Light/Dark mode
  - Use `ThemeProvider` with `shared_preferences` for persistence
- **Notifications**:
  - Master switch to enable/disable all reminders
  - Individual habit notification toggles
- **Data Management**:
  - "Reset All Data" button with confirmation dialog
  - Export data option (JSON/CSV)
- **About Section**:
  - App version
  - Credits/attributions

## State Management (Provider)

### HabitProvider
**File**: `lib/providers/habit_provider.dart`
- Extends `ChangeNotifier`
- Methods:
  - `loadHabits()` - Load from database
  - `addHabit(Habit habit)` - Add new habit
  - `updateHabit(Habit habit)` - Update existing
  - `deleteHabit(int id)` - Delete habit
  - `toggleCompletion(int habitId, DateTime date)` - Toggle completion
  - `getStreak(int habitId)` - Calculate streak
  - `getCompletionRate(int habitId, DateTimeRange range)` - Get completion stats
- Notifies listeners on changes

### ThemeProvider
**File**: `lib/providers/theme_provider.dart`
- Manages theme mode (light/dark)
- Persists preference using `shared_preferences`
- Provides `ThemeData` based on mode

## Database Helper

**File**: `lib/database/habit_database.dart`
- Singleton pattern
- Initialize database on first access
- Create tables if not exist
- CRUD operations:
  - `insertHabit(Habit habit)`
  - `getAllHabits()`
  - `updateHabit(Habit habit)`
  - `deleteHabit(int id)`
  - `insertCompletion(HabitCompletion completion)`
  - `getCompletions(int habitId, DateTimeRange? range)`
  - `getCompletionForDate(int habitId, DateTime date)`

## Models

### Habit Model
**File**: `lib/models/habit_model.dart`
```dart
class Habit {
  final int? id;
  final String name;
  final String frequency; // 'daily' or 'monday,wednesday,friday'
  final String? reminderTime; // 'HH:mm' format
  final String color; // Hex color
  final DateTime createdAt;

  // Methods: toMap(), fromMap(), isScheduledForDate(DateTime date)
}
```

### HabitCompletion Model
**File**: `lib/models/habit_completion.dart`
```dart
class HabitCompletion {
  final int? id;
  final int habitId;
  final DateTime date;
  final bool completed;
  final DateTime createdAt;

  // Methods: toMap(), fromMap()
}
```

## UI/UX Guidelines

- **Color Scheme**: Use Material 3 color scheme with seed color (e.g., Colors.blue or Colors.purple)
- **Cards**: Use `Card` widgets with elevation for habit items
- **Icons**: Use Material Icons consistently
- **Animations**: Add subtle animations for:
  - Checkmark completion
  - Streak updates
  - Page transitions
- **Empty States**: Friendly messages with illustrations/icons
- **Loading States**: Show CircularProgressIndicator when loading data
- **Error Handling**: Display user-friendly error messages with SnackBar

## Main App Entry Point

**File**: `lib/main.dart`
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize database
  await HabitDatabase.instance.init();
  
  // Initialize notifications
  await NotificationHelper.initialize();
  
  // Load theme preference
  final themeProvider = ThemeProvider();
  await themeProvider.loadTheme();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => HabitProvider()),
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Habit Tracker',
          theme: ThemeData.light(useMaterial3: true),
          darkTheme: ThemeData.dark(useMaterial3: true),
          themeMode: themeProvider.themeMode,
          home: const SplashScreen(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
```

## Platform-Specific Configuration

### Android
- Add notification permissions in `AndroidManifest.xml`
- Configure notification channels
- Set minimum SDK version (21+)

### iOS
- Add notification permissions in `Info.plist`
- Configure notification capabilities in Xcode

## Testing Considerations

- Unit tests for:
  - Database operations
  - Streak calculation logic
  - Date utilities
- Widget tests for:
  - Habit card display
  - Form validation
- Integration tests for:
  - Complete user flows (add habit → track → view progress)

## Additional Features to Consider

- Habit categories/tags
- Habit notes/journal entries
- Habit sharing/export
- Widget support (Android/iOS)
- Backup/restore functionality
- Achievement badges for milestones
- Habit templates/presets

## Implementation Order

1. Set up project structure and dependencies
2. Create database schema and helper
3. Create models
4. Implement HabitProvider
5. Build SplashScreen and HomeScreen
6. Implement Add/Edit Habit screens
7. Add daily tracking functionality
8. Build Progress/Stats screen
9. Implement notifications
10. Add Settings screen
11. Polish UI/UX and add animations
12. Test and fix bugs

---

**Note**: This prompt provides a comprehensive blueprint for recreating the Habit Tracker app. Follow the structure, implement each component as described, and ensure proper state management and data persistence throughout the application.

