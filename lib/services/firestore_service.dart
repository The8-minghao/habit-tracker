import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/habit_model.dart';
import '../models/habit_log.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ========== Habits Collection ==========
  Future<String> createHabit(String userId, Habit habit) async {
    final docRef = await _firestore.collection('habits').add(habit.toMap());
    return docRef.id;
  }

  Future<void> updateHabit(String habitId, Habit habit) async {
    await _firestore.collection('habits').doc(habitId).update(habit.toMap());
  }

  Future<void> deleteHabit(String habitId) async {
    // Delete habit and all related logs
    final batch = _firestore.batch();
    
    // Delete habit
    batch.delete(_firestore.collection('habits').doc(habitId));
    
    // Delete all logs for this habit
    final logsSnapshot = await _firestore
        .collection('habit_logs')
        .where('habitId', isEqualTo: habitId)
        .get();
    
    for (var doc in logsSnapshot.docs) {
      batch.delete(doc.reference);
    }
    
    await batch.commit();
  }

  Stream<List<Habit>> getHabitsStream(String userId) {
    return _firestore
        .collection('habits')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Habit.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<List<Habit>> getHabits(String userId) async {
    final snapshot = await _firestore
        .collection('habits')
        .where('userId', isEqualTo: userId)
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .get();
    
    return snapshot.docs
        .map((doc) => Habit.fromMap(doc.data(), doc.id))
        .toList();
  }

  Future<Habit?> getHabit(String habitId) async {
    final doc = await _firestore.collection('habits').doc(habitId).get();
    if (!doc.exists) return null;
    return Habit.fromMap(doc.data()!, doc.id);
  }

  // ========== Habit Logs Collection ==========
  Future<String> createHabitLog(HabitLog log) async {
    final docRef = await _firestore.collection('habit_logs').add(log.toMap());
    return docRef.id;
  }

  Future<void> updateHabitLog(String logId, HabitLog log) async {
    await _firestore.collection('habit_logs').doc(logId).update(log.toMap());
  }

  Future<void> upsertHabitLog(HabitLog log) async {
    // Check if log exists for this habit and date
    final dateString = log.dateString;
    final existing = await _firestore
        .collection('habit_logs')
        .where('habitId', isEqualTo: log.habitId)
        .where('date', isEqualTo: dateString)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      // Update existing
      await _firestore
          .collection('habit_logs')
          .doc(existing.docs.first.id)
          .update(log.toMap());
    } else {
      // Create new
      await _firestore.collection('habit_logs').add(log.toMap());
    }
  }

  Future<HabitLog?> getHabitLogForDate(String habitId, DateTime date) async {
    final dateString = date.toIso8601String().substring(0, 10);
    final snapshot = await _firestore
        .collection('habit_logs')
        .where('habitId', isEqualTo: habitId)
        .where('date', isEqualTo: dateString)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    return HabitLog.fromMap(snapshot.docs.first.data(), snapshot.docs.first.id);
  }

  Future<List<HabitLog>> getHabitLogs(
    String habitId, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    Query query = _firestore
        .collection('habit_logs')
        .where('habitId', isEqualTo: habitId);

    if (startDate != null) {
      final startString = startDate.toIso8601String().substring(0, 10);
      query = query.where('date', isGreaterThanOrEqualTo: startString);
    }

    if (endDate != null) {
      final endString = endDate.toIso8601String().substring(0, 10);
      query = query.where('date', isLessThanOrEqualTo: endString);
    }

    final snapshot = await query.orderBy('date', descending: true).get();
    
    return snapshot.docs
        .map((doc) => HabitLog.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  Stream<List<HabitLog>> getHabitLogsStream(String habitId) {
    return _firestore
        .collection('habit_logs')
        .where('habitId', isEqualTo: habitId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => HabitLog.fromMap(doc.data(), doc.id))
            .toList());
  }

  // ========== Statistics Computation ==========
  Future<Map<String, dynamic>> computeHabitStatistics(
    String habitId,
    Habit habit,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Week starts from Monday (weekday 1) of current week
    final weekStart = DateTime(today.year, today.month, today.day)
        .subtract(Duration(days: now.weekday - 1));
    final monthStart = DateTime(now.year, now.month, 1);

    // Get all logs for this habit
    final allLogs = await getHabitLogs(habitId);
    
    // Calculate streaks
    final streakData = _calculateStreaks(habit, allLogs, today);
    
    // Calculate completion rates
    final weeklyRate = await _calculateCompletionRate(
      habit,
      allLogs,
      weekStart,
      today,
    );
    
    final monthlyRate = await _calculateCompletionRate(
      habit,
      allLogs,
      monthStart,
      today,
    );

    final totalCompletions = allLogs.where((log) => log.isCompleted).length;
    final totalScheduled = _countScheduledDays(habit, habit.startDate, today);

    return {
      'currentStreak': streakData['current'] as int,
      'longestStreak': streakData['longest'] as int,
      'weeklyCompletionRate': weeklyRate,
      'monthlyCompletionRate': monthlyRate,
      'totalCompletions': totalCompletions,
      'totalScheduledDays': totalScheduled,
    };
  }

  Map<String, int> _calculateStreaks(
    Habit habit,
    List<HabitLog> logs,
    DateTime today,
  ) {
    // Sort logs by date ascending
    final sortedLogs = List<HabitLog>.from(logs)
      ..sort((a, b) => a.date.compareTo(b.date));

    // Create a map of date -> completion status
    final logMap = <String, bool>{};
    for (var log in sortedLogs) {
      logMap[log.dateString] = log.isCompleted;
    }

    // Calculate current streak (from today backwards)
    // Only count from habit.startDate onwards (no backdating)
    final habitStart = DateTime(
      habit.startDate.year,
      habit.startDate.month,
      habit.startDate.day,
    );
    
    int currentStreak = 0;
    DateTime cursor = today;
    
    while (true) {
      // Stop if we've gone before the habit start date
      if (cursor.isBefore(habitStart)) {
        break;
      }
      
      if (!habit.isScheduledForDate(cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }

      final dateStr = cursor.toIso8601String().substring(0, 10);
      final completed = logMap[dateStr] ?? false;

      if (completed) {
        currentStreak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // Calculate longest streak
    // Only count from habit.startDate onwards (no backdating)
    // Reuse habitStart from above (already defined for current streak)
    int longestStreak = 0;
    int tempStreak = 0;
    
    // Get all scheduled dates from habit.startDate to today
    DateTime dateCursor = habitStart;
    
    while (!dateCursor.isAfter(today)) {
      if (habit.isScheduledForDate(dateCursor)) {
        final dateStr = dateCursor.toIso8601String().substring(0, 10);
        final completed = logMap[dateStr] ?? false;

        if (completed) {
          tempStreak++;
          longestStreak = tempStreak > longestStreak ? tempStreak : longestStreak;
        } else {
          tempStreak = 0;
        }
      }
      dateCursor = dateCursor.add(const Duration(days: 1));
    }

    return {'current': currentStreak, 'longest': longestStreak};
  }

  Future<double> _calculateCompletionRate(
    Habit habit,
    List<HabitLog> logs,
    DateTime startDate,
    DateTime endDate,
  ) async {
    int scheduledDays = 0;
    int completedDays = 0;

    final logMap = <String, bool>{};
    for (var log in logs) {
      logMap[log.dateString] = log.isCompleted;
    }

    // Normalize dates to ensure proper comparison
    final requestedStart = DateTime(startDate.year, startDate.month, startDate.day);
    final requestedEnd = DateTime(endDate.year, endDate.month, endDate.day);
    final habitStart = DateTime(
      habit.startDate.year,
      habit.startDate.month,
      habit.startDate.day,
    );
    
    // Stats only count from habit creation date onwards
    // Use the later of requested start or habit start date
    final effectiveStart = requestedStart.isBefore(habitStart) ? habitStart : requestedStart;
    final effectiveEnd = requestedEnd.isBefore(habitStart) ? habitStart : requestedEnd;
    
    // If effective range is invalid, return 0
    if (effectiveStart.isAfter(effectiveEnd)) {
      return 0.0;
    }
    
    DateTime cursor = effectiveStart;
    final endInclusive = effectiveEnd.add(const Duration(days: 1)); // Make exclusive for comparison
    
    while (cursor.isBefore(endInclusive)) {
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

    return scheduledDays > 0 ? completedDays / scheduledDays : 0.0;
  }

  int _countScheduledDays(Habit habit, DateTime startDate, DateTime endDate) {
    int count = 0;
    DateTime cursor = startDate;
    while (!cursor.isAfter(endDate)) {
      if (habit.isScheduledForDate(cursor)) {
        count++;
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return count;
  }
}

