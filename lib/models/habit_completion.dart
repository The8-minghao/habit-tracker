class HabitCompletion {
  final int? id;
  final int habitId;
  final DateTime date; // store as YYYY-MM-DD
  final bool completed;
  final DateTime createdAt;

  HabitCompletion({
    this.id,
    required this.habitId,
    required this.date,
    required this.completed,
    required this.createdAt,
  });

  HabitCompletion copyWith({
    int? id,
    int? habitId,
    DateTime? date,
    bool? completed,
    DateTime? createdAt,
  }) {
    return HabitCompletion(
      id: id ?? this.id,
      habitId: habitId ?? this.habitId,
      date: date ?? this.date,
      completed: completed ?? this.completed,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'habit_id': habitId,
        'date': date.toIso8601String().substring(0, 10),
        'completed': completed ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory HabitCompletion.fromMap(Map<String, dynamic> map) => HabitCompletion(
        id: map['id'] as int?,
        habitId: map['habit_id'] as int,
        date: DateTime.parse(map['date'] as String),
        completed: (map['completed'] as int) == 1,
        createdAt: DateTime.parse(map['created_at'] as String),
      );
}

