import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import '../../domain/entities/schedule_item.dart';

import '../../../../core/notifications/schedule_item_notification_scheduler.dart';

class ScheduleItemController extends ChangeNotifier {
  ScheduleItemController() {
    _items = _box.values.toList();
  }

  final Box<ScheduleItem> _box = Hive.box<ScheduleItem>('scheduleItems');

  final ScheduleItemNotificationScheduler _notificationScheduler =
      ScheduleItemNotificationScheduler();

  late final List<ScheduleItem> _items;

  List<ScheduleItem> get items => _items;

  Future<void> addItem(ScheduleItem item) async {
    await _box.put(item.id, item);

    await _notificationScheduler.schedule(item);

    _items.clear();

    _items.addAll(_box.values);

    debugPrint(
      'Schedule Item Saved: '
      '${item.title} '
      '(${item.type.name})',
    );

    notifyListeners();
  }

  Future<void> deleteItem(String id) async {
    final item = _box.get(id);

    if (item != null) {
      await _notificationScheduler.cancel(item);
    }

    await _box.delete(id);

    _items.clear();

    _items.addAll(_box.values);

    notifyListeners();
  }

  Future<void> deleteSeries(String recurrenceSeriesId) async {
    final itemsToDelete = _box.values
        .where((item) => item.recurrenceSeriesId == recurrenceSeriesId)
        .toList();

    for (final item in itemsToDelete) {
      await _notificationScheduler.cancel(item);

      await _box.delete(item.id);
    }

    _items.clear();
    _items.addAll(_box.values);

    notifyListeners();
  }

  Future<void> updateItem(ScheduleItem item) async {
    await _box.put(item.id, item);

    await _notificationScheduler.schedule(item);

    _items.clear();

    _items.addAll(_box.values);

    notifyListeners();
  }

  Future<void> updateSeries(ScheduleItem updatedItem) async {
    final itemsToUpdate = _box.values
        .where(
          (item) => item.recurrenceSeriesId == updatedItem.recurrenceSeriesId,
        )
        .toList();

    for (final item in itemsToUpdate) {
      final newItem = ScheduleItem(
        id: item.id,
        type: updatedItem.type,
        title: updatedItem.title,
        notes: updatedItem.notes,
        subtype: updatedItem.subtype,
        dateTime: item.dateTime,
        completed: item.completed,
        notificationsEnabled: updatedItem.notificationsEnabled,
        reminderMinutesBefore: updatedItem.reminderMinutesBefore,
        notificationId: item.notificationId,
        recurring: item.recurring,
        recurrenceType: updatedItem.recurrenceType,
        recurrenceSeriesId: item.recurrenceSeriesId,
      );

      await _box.put(newItem.id, newItem);

      await _notificationScheduler.schedule(newItem);
    }

    _items.clear();
    _items.addAll(_box.values);

    notifyListeners();
  }

  Future<void> toggleCompleted(ScheduleItem item) async {
    final updatedItem = ScheduleItem(
      id: item.id,
      type: item.type,
      title: item.title,
      notes: item.notes,
      subtype: item.subtype,
      dateTime: item.dateTime,

      completed: !item.completed,

      notificationsEnabled: item.notificationsEnabled,

      reminderMinutesBefore: item.reminderMinutesBefore,

      notificationId: item.notificationId,

      recurring: item.recurring,

      recurrenceType: item.recurrenceType,
    );
    await _box.put(updatedItem.id, updatedItem);

    _items.clear();
    _items.addAll(_box.values);

    notifyListeners();
  }
}
