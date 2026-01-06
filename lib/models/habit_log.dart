class HabitLog {
  final String? logId;
  final String habitId;
  final String userId;
  final DateTime date; // stored as date only (YYYY-MM-DD)
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime createdAt;

  HabitLog({
    this.logId,
    required this.habitId,
    required this.userId,
    required this.date,
    required this.isCompleted,
    this.completedAt,
    required this.createdAt,
  });

  HabitLog copyWith({
    String? logId,
    String? habitId,
    String? userId,
    DateTime? date,
    bool? isCompleted,
    DateTime? completedAt,
    DateTime? createdAt,
  }) {
    return HabitLog(
      logId: logId ?? this.logId,
      habitId: habitId ?? this.habitId,
      userId: userId ?? this.userId,
      date: date ?? this.date,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        if (logId != null) 'logId': logId,
        'habitId': habitId,
        'userId': userId,
        'date': date.toIso8601String().substring(0, 10), // YYYY-MM-DD
        'isCompleted': isCompleted,
        if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
      };

  factory HabitLog.fromMap(Map<String, dynamic> map, String id) => HabitLog(
        logId: id,
        habitId: map['habitId'] as String,
        userId: map['userId'] as String,
        date: DateTime.parse(map['date'] as String),
        isCompleted: map['isCompleted'] as bool,
        completedAt: map['completedAt'] != null
            ? DateTime.parse(map['completedAt'] as String)
            : null,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );

  // Helper to get date string for queries
  String get dateString => date.toIso8601String().substring(0, 10);
}

