/// Computed statistics for a habit - NOT stored in database
/// All values are calculated dynamically from habit_logs
class HabitStatistics {
  final String habitId;
  final int currentStreak;
  final int longestStreak;
  final double dailyCompletionRate; // 0.0 to 1.0
  final double weeklyCompletionRate; // 0.0 to 1.0
  final double monthlyCompletionRate; // 0.0 to 1.0
  final int totalCompletions;
  final int totalScheduledDays;

  HabitStatistics({
    required this.habitId,
    required this.currentStreak,
    required this.longestStreak,
    required this.dailyCompletionRate,
    required this.weeklyCompletionRate,
    required this.monthlyCompletionRate,
    required this.totalCompletions,
    required this.totalScheduledDays,
  });

  Map<String, dynamic> toMap() => {
        'habitId': habitId,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
        'dailyCompletionRate': dailyCompletionRate,
        'weeklyCompletionRate': weeklyCompletionRate,
        'monthlyCompletionRate': monthlyCompletionRate,
        'totalCompletions': totalCompletions,
        'totalScheduledDays': totalScheduledDays,
      };
}

