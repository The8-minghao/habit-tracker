class Habit {
  final String? habitId;
  final String userId;
  final String title;
  final String? description;
  final String? category;
  final String schedule; // 'daily' or 'monday,wednesday,friday'
  final String? reminderTime; // 'HH:mm'
  final DateTime startDate;
  final bool isActive;
  final DateTime createdAt;
  final String color; // hex string for UI

  Habit({
    this.habitId,
    required this.userId,
    required this.title,
    this.description,
    this.category,
    required this.schedule,
    this.reminderTime,
    required this.startDate,
    this.isActive = true,
    required this.createdAt,
    this.color = '#2196F3', // default blue
  });

  Habit copyWith({
    String? habitId,
    String? userId,
    String? title,
    String? description,
    String? category,
    String? schedule,
    String? reminderTime,
    DateTime? startDate,
    bool? isActive,
    DateTime? createdAt,
    String? color,
  }) {
    return Habit(
      habitId: habitId ?? this.habitId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      schedule: schedule ?? this.schedule,
      reminderTime: reminderTime ?? this.reminderTime,
      startDate: startDate ?? this.startDate,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      color: color ?? this.color,
    );
  }

  Map<String, dynamic> toMap() => {
        if (habitId != null) 'habitId': habitId,
        'userId': userId,
        'title': title,
        if (description != null) 'description': description,
        if (category != null) 'category': category,
        'schedule': schedule,
        if (reminderTime != null) 'reminderTime': reminderTime,
        'startDate': startDate.toIso8601String(),
        'isActive': isActive,
        'createdAt': createdAt.toIso8601String(),
        'color': color,
      };

  factory Habit.fromMap(Map<String, dynamic> map, String id) => Habit(
        habitId: id,
        userId: map['userId'] as String,
        title: map['title'] as String,
        description: map['description'] as String?,
        category: map['category'] as String?,
        schedule: map['schedule'] as String,
        reminderTime: map['reminderTime'] as String?,
        startDate: DateTime.parse(map['startDate'] as String),
        isActive: map['isActive'] as bool? ?? true,
        createdAt: DateTime.parse(map['createdAt'] as String),
        color: map['color'] as String? ?? '#2196F3',
      );

  bool isScheduledForDate(DateTime date) {
    if (schedule.toLowerCase() == 'daily') return true;
    final weekdayNames = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    final weekday = weekdayNames[date.weekday - 1];
    final days = schedule
        .split(',')
        .map((d) => d.trim().toLowerCase())
        .where((d) => d.isNotEmpty)
        .toList();
    return days.contains(weekday);
  }

  // For backward compatibility with existing code
  String get name => title;
  int? get id => habitId != null ? int.tryParse(habitId!) : null;
}
