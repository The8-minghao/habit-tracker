import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import '../providers/habit_provider.dart';
import '../utils/date_utils.dart';

class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  late DateTime _selectedDate;
  late int _selectedYear;
  late int _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = now;
    _selectedYear = now.year;
    _selectedMonth = now.month;
  }

  Future<void> _selectMonthYear(BuildContext context) async {
    final now = DateTime.now();
    final years = List.generate(now.year - 2019, (i) => 2020 + i);
    final months = List.generate(12, (i) => i + 1);
    // Get localized month names
    final monthNames = months.map((m) => DateFormat('MMMM').format(DateTime(2000, m))).toList();

    int? tempYear = _selectedYear;
    int? tempMonth = _selectedMonth;

    await showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Month & Year',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Year',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: tempYear,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: years.map((year) {
                            return DropdownMenuItem(
                              value: year,
                              child: Text(year.toString()),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setModalState(() {
                              tempYear = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Month',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<int>(
                          value: tempMonth,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          items: months.asMap().entries.map((entry) {
                            final month = entry.value;
                            final monthName = monthNames[entry.key];
                            return DropdownMenuItem(
                              value: month,
                              child: Text(monthName),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setModalState(() {
                              tempMonth = value;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      if (tempYear != null && tempMonth != null) {
                        setState(() {
                          _selectedYear = tempYear!;
                          _selectedMonth = tempMonth!;
                          _selectedDate = DateTime(_selectedYear, _selectedMonth, 1);
                        });
                        Navigator.pop(context);
                      }
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final monthName = DateFormat('MMMM yyyy').format(DateTime(_selectedYear, _selectedMonth));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () => _selectMonthYear(context),
            tooltip: 'Select Month & Year',
          ),
        ],
      ),
      body: Consumer<HabitProvider>(
        builder: (context, provider, _) {
          if (provider.habits.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.bar_chart, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No habits yet',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Create habits to see your progress',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            );
          }

          return FutureBuilder<Map<String, dynamic>>(
            future: provider.getMonthlyAggregatedStats(_selectedYear, _selectedMonth),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final stats = snapshot.data!;
              final dailyData = stats['dailyCompletionMap'] as Map<String, Set<String>>?;

              return RefreshIndicator(
                onRefresh: () async {
                  setState(() {});
                },
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Month/Year Selector Card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  monthName,
                                  style: Theme.of(context).textTheme.headlineSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap calendar icon to change',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            IconButton(
                              icon: const Icon(Icons.calendar_month),
                              onPressed: () => _selectMonthYear(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Summary Cards
                    _SummaryCards(stats: stats),
                    const SizedBox(height: 24),

                    // Daily Completion Bar Chart
                    _DailyBarChart(
                      year: _selectedYear,
                      month: _selectedMonth,
                      dailyData: dailyData ?? {},
                    ),
                    const SizedBox(height: 24),

                    // Weekly Breakdown
                    _WeeklyBreakdown(
                      year: _selectedYear,
                      month: _selectedMonth,
                    ),
                    const SizedBox(height: 24),

                    // Habit List with Progress
                    _HabitProgressList(
                      year: _selectedYear,
                      month: _selectedMonth,
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _SummaryCards extends StatelessWidget {
  final Map<String, dynamic> stats;

  const _SummaryCards({required this.stats});

  @override
  Widget build(BuildContext context) {
    final totalHabits = stats['totalHabits'] as int;
    final completionRate = stats['completionRate'] as double;
    final totalActiveDays = stats['totalActiveDays'] as int;
    final longestStreak = stats['longestStreak'] as int;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Summary',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                icon: Icons.list_alt,
                label: 'Total Habits',
                value: totalHabits.toString(),
                color: Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                icon: Icons.check_circle,
                label: 'Completion Rate',
                value: '${(completionRate * 100).toStringAsFixed(0)}%',
                color: Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SummaryCard(
                icon: Icons.calendar_today,
                label: 'Active Days',
                value: totalActiveDays.toString(),
                color: Colors.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SummaryCard(
                icon: Icons.local_fire_department,
                label: 'Longest Streak',
                value: longestStreak.toString(),
                color: Colors.red,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyBarChart extends StatelessWidget {
  final int year;
  final int month;
  final Map<String, Set<String>> dailyData;

  const _DailyBarChart({
    required this.year,
    required this.month,
    required this.dailyData,
  });

  @override
  Widget build(BuildContext context) {
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 0);
    final today = DateUtilsHelper.asDate(DateTime.now());
    final effectiveEnd = monthEnd.isAfter(today) ? today : DateUtilsHelper.asDate(monthEnd);

    final days = <DateTime>[];
    DateTime cursor = DateUtilsHelper.asDate(monthStart);
    while (!cursor.isAfter(effectiveEnd)) {
      days.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }

    if (days.isEmpty) {
      return const SizedBox.shrink();
    }

    // Find max completions for scaling
    int maxCompletions = 1;
    for (var day in days) {
      final dateStr = day.toIso8601String().substring(0, 10);
      final count = dailyData[dateStr]?.length ?? 0;
      if (count > maxCompletions) maxCompletions = count;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily Completion',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: days.map((day) {
                  final dateStr = day.toIso8601String().substring(0, 10);
                  final count = dailyData[dateStr]?.length ?? 0;
                  final height = maxCompletions > 0 
                      ? (count / maxCompletions).clamp(0.0, 1.0) 
                      : 0.0;

                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: count > 0 
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey[300],
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                            height: height * 180,
                            width: double.infinity,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            day.day.toString(),
                            style: Theme.of(context).textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyBreakdown extends StatelessWidget {
  final int year;
  final int month;

  const _WeeklyBreakdown({required this.year, required this.month});

  @override
  Widget build(BuildContext context) {
    return Consumer<HabitProvider>(
      builder: (context, provider, _) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: provider.getWeeklyBreakdown(year, month),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }

            final weeks = snapshot.data!;
            if (weeks.isEmpty) {
              return const SizedBox.shrink();
            }

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Breakdown',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    ...weeks.map((week) {
                      final weekStart = week['startDate'] as DateTime;
                      final weekEnd = week['endDate'] as DateTime;
                      final rate = week['completionRate'] as double;
                      final completed = week['completedDays'] as int;
                      final scheduled = week['scheduledDays'] as int;
                      final weekNum = week['weekNumber'] as int;

                      final dateRange = '${DateFormat('MMM d').format(weekStart)} - ${DateFormat('MMM d').format(weekEnd)}';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Week $weekNum',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  '${(rate * 100).toStringAsFixed(0)}%',
                                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).colorScheme.primary,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dateRange,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              value: rate.clamp(0.0, 1.0),
                              backgroundColor: Colors.grey[300],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$completed of $scheduled days completed',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _HabitProgressList extends StatelessWidget {
  final int year;
  final int month;

  const _HabitProgressList({required this.year, required this.month});

  Color _parseHabitColor(String colorString) {
    try {
      return Color(int.parse(colorString.replaceFirst('#', ''), radix: 16));
    } catch (_) {
      return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<HabitProvider>(
      builder: (context, provider, _) {
        if (provider.habits.isEmpty) {
          return const SizedBox.shrink();
        }

        final monthStart = DateTime(year, month, 1);
        final monthEnd = DateTime(year, month + 1, 0);
        final today = DateUtilsHelper.asDate(DateTime.now());
        final effectiveEnd = monthEnd.isAfter(today) 
            ? today 
            : DateUtilsHelper.asDate(monthEnd);
        final range = DateTimeRange(
          start: DateUtilsHelper.asDate(monthStart),
          end: effectiveEnd,
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Habit Progress',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            ...provider.habits.map((habit) {
              if (habit.habitId == null) return const SizedBox.shrink();
              
              return FutureBuilder<Map<String, dynamic>>(
                future: provider.getCompletionStats(habit.habitId!, range),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    );
                  }

                  final stats = snapshot.data!;
                  final rate = stats['completionRate'] as double;
                  final completedDays = stats['completedDays'] as int;
                  final scheduledDays = stats['scheduledDays'] as int;
                  final percent = (rate * 100).toStringAsFixed(0);
                  final habitColor = _parseHabitColor(habit.color);

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  habit.title,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                              ),
                              Text(
                                '$percent%',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: habitColor,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: rate.clamp(0.0, 1.0),
                            backgroundColor: habitColor.withValues(alpha: 0.1),
                            valueColor: AlwaysStoppedAnimation<Color>(habitColor),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$completedDays of $scheduledDays days completed',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            }).toList(),
          ],
        );
      },
    );
  }
}
