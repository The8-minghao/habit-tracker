import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_model.dart';
import '../providers/habit_provider.dart';
import '../utils/date_utils.dart';
import 'streak_indicator.dart';

class HabitCard extends StatelessWidget {
  final Habit habit;
  final VoidCallback onToggle;
  final VoidCallback onEdit;

  const HabitCard({
    super.key,
    required this.habit,
    required this.onToggle,
    required this.onEdit,
  });

  Color _parseColor() {
    try {
      return Color(int.parse(habit.color.replaceFirst('#', ''), radix: 16));
    } catch (_) {
      return const Color(0xFF4A90E2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtilsHelper.asDate(DateTime.now());
    final habitColor = _parseColor();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: habitColor.withValues(alpha: 0.2),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onToggle,
          onLongPress: onEdit,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Row
                Row(
                  children: [
                    // Completion Checkbox
                    if (habit.habitId != null)
                      FutureBuilder(
                        future: context
                            .read<HabitProvider>()
                            .getCompletionForDate(habit.habitId!, today),
                        builder: (context, snapshot) {
                          final completed = snapshot.data?.isCompleted ?? false;
                          return GestureDetector(
                            onTap: onToggle,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: completed
                                    ? habitColor
                                    : Colors.transparent,
                                border: Border.all(
                                  color: completed
                                      ? habitColor
                                      : Colors.grey[400]!,
                                  width: 2.5,
                                ),
                              ),
                              child: completed
                                  ? const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          );
                        },
                      )
                    else
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.grey[400]!,
                            width: 2.5,
                          ),
                        ),
                      ),
                    const SizedBox(width: 16),
                    
                    // Habit Title
                    Expanded(
                      child: Text(
                        habit.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    
                    // Edit Icon
                    IconButton(
                      icon: Icon(
                        Icons.more_vert,
                        color: Colors.grey[600],
                      ),
                      onPressed: onEdit,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                
                if (habit.habitId != null) ...[
                  const SizedBox(height: 16),
                  
                  // Streak Indicator
                  FutureBuilder<int>(
                    future: context.read<HabitProvider>().getStreak(habit.habitId!),
                    builder: (context, snapshot) {
                      final streak = snapshot.data ?? 0;
                      return Row(
                        children: [
                          Icon(
                            Icons.local_fire_department,
                            size: 18,
                            color: streak > 0
                                ? Colors.orange
                                : Colors.grey[400],
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$streak day streak',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: streak > 0
                                  ? Colors.orange
                                  : Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Weekly Progress
                  Builder(
                    builder: (context) {
                      final now = DateTime.now();
                      final weekStart = DateUtilsHelper.asDate(
                        today.subtract(Duration(days: now.weekday - 1)),
                      );
                      return FutureBuilder<double>(
                        future: context.read<HabitProvider>().getCompletionRate(
                              habit.habitId!,
                              DateTimeRange(
                                start: weekStart,
                                end: today,
                              ),
                            ),
                        builder: (context, snapshot) {
                          final rate = snapshot.data ?? 0;
                          final percent = (rate * 100).toStringAsFixed(0);
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'This Week',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  Text(
                                    '$percent%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: habitColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: rate.clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: habitColor.withValues(alpha: 0.1),
                                  valueColor: AlwaysStoppedAnimation<Color>(habitColor),
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
