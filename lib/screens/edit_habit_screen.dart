import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/habit_model.dart';
import '../providers/habit_provider.dart';
import '../providers/notification_provider.dart';

class EditHabitScreen extends StatefulWidget {
  final Habit habit;
  const EditHabitScreen({super.key, required this.habit});

  @override
  State<EditHabitScreen> createState() => _EditHabitScreenState();
}

class _EditHabitScreenState extends State<EditHabitScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late bool _daily;
  late Set<String> _days;
  late bool _reminderEnabled;
  TimeOfDay? _reminderTime;
  late Color _selectedColor;

  final _colorOptions = <Color>[
    Colors.blue,
    Colors.purple,
    Colors.green,
    Colors.orange,
    Colors.pink,
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.habit.title);
    _daily = widget.habit.schedule == 'daily';
    _days = _daily ? {} : widget.habit.schedule.split(',').map((e) => e.trim()).toSet();
    _reminderEnabled = widget.habit.reminderTime != null;
    if (widget.habit.reminderTime != null) {
      final parts = widget.habit.reminderTime!.split(':');
      if (parts.length == 2) {
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour != null && minute != null) {
          _reminderTime = TimeOfDay(hour: hour, minute: minute);
        }
      }
    }
    _selectedColor = Color(int.parse(widget.habit.color.replaceFirst('#', ''), radix: 16));
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? TimeOfDay.now(),
    );
    if (result != null) {
      setState(() => _reminderTime = result);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_daily && _days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one day')),
      );
      return;
    }
    final frequency = _daily ? 'daily' : _days.join(',');
    final reminderString = (_reminderEnabled && _reminderTime != null)
        ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}'
        : null;
    final updated = widget.habit.copyWith(
      title: _nameController.text.trim(),
      schedule: frequency,
      reminderTime: reminderString,
      color: '#${_selectedColor.value.toRadixString(16).padLeft(8, '0').toUpperCase()}',
    );
    await context.read<HabitProvider>().updateHabit(updated);
    if (mounted && updated.habitId != null) {
      if (reminderString != null) {
        await context.read<NotificationProvider>().scheduleHabitReminder(
              habitId: updated.habitId!,
              name: updated.title,
              timeString: reminderString,
            );
      } else {
        await context.read<NotificationProvider>().cancelHabitReminder(updated.habitId!);
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete habit'),
        content: const Text('Are you sure you want to delete this habit?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true && widget.habit.habitId != null) {
      await context.read<HabitProvider>().deleteHabit(widget.habit.habitId!);
      await context.read<NotificationProvider>().cancelHabitReminder(widget.habit.habitId!);
      if (!mounted) return;
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Habit')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Habit name'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Name is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Daily')),
                  ButtonSegment(value: false, label: Text('Specific Days')),
                ],
                selected: {_daily},
                onSelectionChanged: (value) => setState(() => _daily = value.first),
              ),
              if (!_daily) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final day in const [
                      'monday',
                      'tuesday',
                      'wednesday',
                      'thursday',
                      'friday',
                      'saturday',
                      'sunday'
                    ])
                      FilterChip(
                        label: Text(day.substring(0, 3).toUpperCase()),
                        selected: _days.contains(day),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _days.add(day);
                            } else {
                              _days.remove(day);
                            }
                          });
                        },
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Reminder'),
                value: _reminderEnabled,
                onChanged: (value) => setState(() => _reminderEnabled = value),
              ),
              if (_reminderEnabled)
                ListTile(
                  title: Text(_reminderTime == null
                      ? 'Pick reminder time'
                      : 'Reminder: ${_reminderTime!.format(context)}'),
                  trailing: const Icon(Icons.access_time),
                  onTap: _pickTime,
                ),
              const SizedBox(height: 16),
              const Text('Color'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: _colorOptions
                    .map(
                      (c) => GestureDetector(
                        onTap: () => setState(() => _selectedColor = c),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _selectedColor == c ? Colors.black : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _delete,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _save,
                      child: const Text('Update'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

