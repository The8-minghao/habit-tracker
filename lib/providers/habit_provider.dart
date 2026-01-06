import 'package:flutter/material.dart';

import '../models/habit_log.dart';
import '../models/habit_model.dart';
import '../models/habit_statistics.dart';
import '../services/firestore_service.dart';
import '../utils/date_utils.dart';

class HabitProvider extends ChangeNotifier {
  final List<Habit> _habits = [];
  final FirestoreService _firestore = FirestoreService();
  String? _userId;

  List<Habit> get habits => List.unmodifiable(_habits);

  void setUserId(String userId) {
    _userId = userId;
    _setupStream();
  }

  void _setupStream() {
    if (_userId == null) return;
    
    _firestore.getHabitsStream(_userId!).listen((habits) {
      _habits
        ..clear()
        ..addAll(habits);
      notifyListeners();
    });
  }

  Future<void> loadHabits() async {
    if (_userId == null) return;
    final data = await _firestore.getHabits(_userId!);
    _habits
      ..clear()
      ..addAll(data);
    notifyListeners();
  }

  Future<String?> addHabit(Habit habit) async {
    if (_userId == null) return null;
    try {
      final habitId = await _firestore.createHabit(_userId!, habit);
      await loadHabits();
      return habitId;
    } catch (e) {
      debugPrint('Error adding habit: $e');
      return null;
    }
  }

  Future<void> updateHabit(Habit habit) async {
    if (habit.habitId == null) return;
    try {
      await _firestore.updateHabit(habit.habitId!, habit);
      await loadHabits();
    } catch (e) {
      debugPrint('Error updating habit: $e');
    }
  }

  Future<void> deleteHabit(String habitId) async {
    try {
      await _firestore.deleteHabit(habitId);
      await loadHabits();
    } catch (e) {
      debugPrint('Error deleting habit: $e');
    }
  }

  Future<HabitLog?> getCompletionForDate(String habitId, DateTime date) async {
    if (_userId == null) return null;
    final targetDate = DateUtilsHelper.asDate(date);
    return await _firestore.getHabitLogForDate(habitId, targetDate);
  }

  Future<void> toggleCompletion(String habitId, DateTime date) async {
    if (_userId == null) return;
    
    final targetDate = DateUtilsHelper.asDate(date);
    final existing = await _firestore.getHabitLogForDate(habitId, targetDate);
    
    final log = HabitLog(
      logId: existing?.logId,
      habitId: habitId,
      userId: _userId!,
      date: targetDate,
      isCompleted: existing == null ? true : !existing.isCompleted,
      completedAt: existing == null || !existing.isCompleted 
          ? DateTime.now() 
          : existing.completedAt,
      createdAt: existing?.createdAt ?? DateTime.now(),
    );
    
    await _firestore.upsertHabitLog(log);
    notifyListeners();
  }

  Future<HabitStatistics> getStatistics(String habitId) async {
    final habit = _habits.firstWhere((h) => h.habitId == habitId);
    final statsData = await _firestore.computeHabitStatistics(habitId, habit);
    
    // Get today's date for daily rate
    final today = DateUtilsHelper.asDate(DateTime.now());
    final todayLog = await _firestore.getHabitLogForDate(habitId, today);
    final dailyRate = habit.isScheduledForDate(today) && (todayLog?.isCompleted == true) 
        ? 1.0 
        : 0.0;

    return HabitStatistics(
      habitId: habitId,
      currentStreak: statsData['currentStreak'] as int,
      longestStreak: statsData['longestStreak'] as int,
      dailyCompletionRate: dailyRate,
      weeklyCompletionRate: statsData['weeklyCompletionRate'] as double,
      monthlyCompletionRate: statsData['monthlyCompletionRate'] as double,
      totalCompletions: statsData['totalCompletions'] as int,
      totalScheduledDays: statsData['totalScheduledDays'] as int,
    );
  }

  Future<int> getStreak(String habitId) async {
    final stats = await getStatistics(habitId);
    return stats.currentStreak;
  }

  Future<Map<String, dynamic>> getCompletionStats(String habitId, DateTimeRange range) async {
    // Calculate completion stats for the specific range provided
    final habit = _habits.firstWhere((h) => h.habitId == habitId);
    
    // Normalize dates to ensure proper comparison
    final requestedStart = DateUtilsHelper.asDate(range.start);
    final requestedEnd = DateUtilsHelper.asDate(range.end);
    final habitStart = DateUtilsHelper.asDate(habit.startDate);
    
    // Stats only count from habit creation date onwards
    // Use the later of requested start or habit start date
    final effectiveStart = requestedStart.isBefore(habitStart) ? habitStart : requestedStart;
    final effectiveEnd = requestedEnd.isBefore(habitStart) ? habitStart : requestedEnd;
    
    // If effective range is invalid, return 0
    if (effectiveStart.isAfter(effectiveEnd)) {
      return {
        'completionRate': 0.0,
        'completedDays': 0,
        'scheduledDays': 0,
      };
    }
    
    // Fetch logs for the range (include one day buffer to ensure we get all logs)
    final logs = await _firestore.getHabitLogs(
      habitId,
      startDate: effectiveStart.subtract(const Duration(days: 1)),
      endDate: effectiveEnd.add(const Duration(days: 1)),
    );
    
    int scheduledDays = 0;
    int completedDays = 0;
    
    // Create a map of date string to completion status
    final logMap = <String, bool>{};
    for (var log in logs) {
      logMap[log.dateString] = log.isCompleted;
    }
    
    // Iterate through each day in the effective range (inclusive of both start and end)
    DateTime cursor = effectiveStart;
    final endDateInclusive = effectiveEnd.add(const Duration(days: 1)); // Make exclusive for comparison
    
    while (cursor.isBefore(endDateInclusive)) {
      // Only count days when habit is scheduled AND after habit creation
      if (cursor.isAtSameMomentAs(habitStart) || cursor.isAfter(habitStart)) {
        if (habit.isScheduledForDate(cursor)) {
          scheduledDays++;
          final dateStr = cursor.toIso8601String().substring(0, 10);
          if (logMap[dateStr] == true) {
            completedDays++;
          }
        }
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    
    final rate = scheduledDays > 0 ? completedDays / scheduledDays : 0.0;
    
    return {
      'completionRate': rate,
      'completedDays': completedDays,
      'scheduledDays': scheduledDays,
    };
  }

  Future<double> getCompletionRate(String habitId, DateTimeRange range) async {
    // Wrapper method for backward compatibility
    // Uses getCompletionStats internally to ensure consistency
    final stats = await getCompletionStats(habitId, range);
    return stats['completionRate'] as double;
  }

  // Get aggregated statistics for all habits in a given month
  Future<Map<String, dynamic>> getMonthlyAggregatedStats(int year, int month) async {
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 0); // Last day of month
    final today = DateUtilsHelper.asDate(DateTime.now());
    final effectiveEnd = monthEnd.isAfter(today) ? today : DateUtilsHelper.asDate(monthEnd);
    final range = DateTimeRange(start: DateUtilsHelper.asDate(monthStart), end: effectiveEnd);

    int totalHabits = _habits.length;
    int totalScheduledDays = 0;
    int totalCompletedDays = 0;
    int totalActiveDays = 0;
    int longestStreakInMonth = 0;

    // Get daily completion map for all habits
    final dailyCompletionMap = <String, Set<String>>{}; // date -> set of habitIds completed

    for (var habit in _habits) {
      if (habit.habitId == null) continue;
      
      final stats = await getCompletionStats(habit.habitId!, range);
      totalScheduledDays += stats['scheduledDays'] as int;
      totalCompletedDays += stats['completedDays'] as int;

      // Get logs for this habit in the month
      final logs = await _firestore.getHabitLogs(
        habit.habitId!,
        startDate: range.start,
        endDate: range.end,
      );

      // Track daily completions
      for (var log in logs) {
        if (log.isCompleted) {
          dailyCompletionMap.putIfAbsent(log.dateString, () => <String>{}).add(habit.habitId!);
        }
      }

      // Calculate longest streak in this month for this habit
      final habitStart = DateUtilsHelper.asDate(habit.startDate);
      final effectiveStart = range.start.isBefore(habitStart) ? habitStart : range.start;
      
      if (effectiveStart.isBefore(range.end) || effectiveStart.isAtSameMomentAs(range.end)) {
        DateTime cursor = effectiveStart;
        int tempStreak = 0;
        final logMap = <String, bool>{};
        for (var log in logs) {
          logMap[log.dateString] = log.isCompleted;
        }

        while (!cursor.isAfter(range.end)) {
          if (habit.isScheduledForDate(cursor)) {
            final dateStr = cursor.toIso8601String().substring(0, 10);
            if (logMap[dateStr] == true) {
              tempStreak++;
              longestStreakInMonth = tempStreak > longestStreakInMonth ? tempStreak : longestStreakInMonth;
            } else {
              tempStreak = 0;
            }
          }
          cursor = cursor.add(const Duration(days: 1));
        }
      }
    }

    // Count total active days (days with at least one completion)
    totalActiveDays = dailyCompletionMap.length;

    final overallCompletionRate = totalScheduledDays > 0 
        ? totalCompletedDays / totalScheduledDays 
        : 0.0;

    return {
      'totalHabits': totalHabits,
      'completionRate': overallCompletionRate,
      'totalActiveDays': totalActiveDays,
      'longestStreak': longestStreakInMonth,
      'totalScheduledDays': totalScheduledDays,
      'totalCompletedDays': totalCompletedDays,
      'dailyCompletionMap': dailyCompletionMap,
    };
  }

  // Get daily completion data for a specific month (for bar chart)
  Future<Map<String, int>> getDailyCompletionData(int year, int month) async {
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 0);
    final today = DateUtilsHelper.asDate(DateTime.now());
    final effectiveEnd = monthEnd.isAfter(today) ? today : DateUtilsHelper.asDate(monthEnd);
    final range = DateTimeRange(start: DateUtilsHelper.asDate(monthStart), end: effectiveEnd);

    final dailyCounts = <String, int>{};

    for (var habit in _habits) {
      if (habit.habitId == null) continue;
      
      final logs = await _firestore.getHabitLogs(
        habit.habitId!,
        startDate: range.start,
        endDate: range.end,
      );

      for (var log in logs) {
        if (log.isCompleted) {
          dailyCounts[log.dateString] = (dailyCounts[log.dateString] ?? 0) + 1;
        }
      }
    }

    return dailyCounts;
  }

  // Get weekly breakdown for a month
  Future<List<Map<String, dynamic>>> getWeeklyBreakdown(int year, int month) async {
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 0);
    final today = DateUtilsHelper.asDate(DateTime.now());
    final effectiveEnd = monthEnd.isAfter(today) ? today : DateUtilsHelper.asDate(monthEnd);

    final weeks = <Map<String, dynamic>>[];
    
    // Find first Monday of the month (or start of month if it's Monday)
    DateTime weekStart = DateUtilsHelper.asDate(monthStart);
    if (weekStart.weekday != 1) {
      weekStart = weekStart.subtract(Duration(days: weekStart.weekday - 1));
    }

    DateTime cursor = weekStart;
    int weekNumber = 1;

    while (cursor.isBefore(effectiveEnd) || cursor.isAtSameMomentAs(effectiveEnd)) {
      DateTime weekEnd = cursor.add(const Duration(days: 6));
      if (weekEnd.isAfter(effectiveEnd)) {
        weekEnd = effectiveEnd;
      }

      // Only include weeks that overlap with the selected month
      if (weekEnd.isBefore(monthStart)) {
        cursor = cursor.add(const Duration(days: 7));
        continue;
      }

      final weekRange = DateTimeRange(
        start: cursor.isBefore(monthStart) ? DateUtilsHelper.asDate(monthStart) : cursor,
        end: weekEnd,
      );

      int weekScheduledDays = 0;
      int weekCompletedDays = 0;

      for (var habit in _habits) {
        if (habit.habitId == null) continue;
        final stats = await getCompletionStats(habit.habitId!, weekRange);
        weekScheduledDays += stats['scheduledDays'] as int;
        weekCompletedDays += stats['completedDays'] as int;
      }

      final weekRate = weekScheduledDays > 0 ? weekCompletedDays / weekScheduledDays : 0.0;

      weeks.add({
        'weekNumber': weekNumber,
        'startDate': weekRange.start,
        'endDate': weekRange.end,
        'scheduledDays': weekScheduledDays,
        'completedDays': weekCompletedDays,
        'completionRate': weekRate,
      });

      cursor = cursor.add(const Duration(days: 7));
      weekNumber++;
    }

    return weeks;
  }

  Future<void> resetAll() async {
    if (_userId == null) return;
    
    // Delete all habits (logs will be deleted via cascade)
    for (var habit in _habits) {
      if (habit.habitId != null) {
        await _firestore.deleteHabit(habit.habitId!);
      }
    }
    
    _habits.clear();
    notifyListeners();
  }

  // Backward compatibility methods
  Future<HabitLog?> getCompletionForDateInt(int? habitId, DateTime date) async {
    if (habitId == null) return null;
    final habit = _habits.firstWhere((h) => h.id == habitId);
    return await getCompletionForDate(habit.habitId!, date);
  }

  Future<void> toggleCompletionInt(int? habitId, DateTime date) async {
    if (habitId == null) return;
    final habit = _habits.firstWhere((h) => h.id == habitId);
    await toggleCompletion(habit.habitId!, date);
  }

  Future<int> getStreakInt(int? habitId) async {
    if (habitId == null) return 0;
    final habit = _habits.firstWhere((h) => h.id == habitId);
    return await getStreak(habit.habitId!);
  }

  Future<double> getCompletionRateInt(int? habitId, DateTimeRange range) async {
    if (habitId == null) return 0.0;
    final habit = _habits.firstWhere((h) => h.id == habitId);
    return await getCompletionRate(habit.habitId!, range);
  }

  Future<void> deleteHabitInt(int? habitId) async {
    if (habitId == null) return;
    final habit = _habits.firstWhere((h) => h.id == habitId);
    if (habit.habitId != null) {
      await deleteHabit(habit.habitId!);
    }
  }
}
