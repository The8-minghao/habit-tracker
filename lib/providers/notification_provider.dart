import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/notification_helper.dart';

class NotificationProvider extends ChangeNotifier {
  static const _keyEnabled = 'notifications_enabled';
  bool _enabled = true;
  bool get enabled => _enabled;

  NotificationProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_keyEnabled) ?? true;
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    _enabled = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyEnabled, value);
    if (!value) {
      await NotificationHelper.cancelAll();
    }
  }

  Future<void> scheduleHabitReminder({
    required String habitId,
    required String name,
    required String timeString,
  }) async {
    if (!_enabled) return;
    final parts = timeString.split(':');
    if (parts.length != 2) return;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return;
    // Use hash of habitId for notification ID
    final notificationId = habitId.hashCode.abs() % 2147483647;
    await NotificationHelper.scheduleHabitReminder(
      id: notificationId,
      title: 'Habit Reminder',
      body: name,
      time: TimeOfDay(hour: hour, minute: minute),
    );
  }

  Future<void> cancelHabitReminder(String habitId) async {
    final notificationId = habitId.hashCode.abs() % 2147483647;
    await NotificationHelper.cancelReminder(notificationId);
  }

  Future<void> cancelAll() async {
    await NotificationHelper.cancelAll();
  }
}

