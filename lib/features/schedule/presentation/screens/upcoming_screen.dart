import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../tasks/presentation/controllers/task_controller.dart';

import '../controllers/schedule_item_controller.dart';
import '../../domain/entities/schedule_item.dart';

class UpcomingEntry {
  final String title;
  final DateTime dateTime;
  final IconData icon;
  final String type;
  final String? recurrence;

  UpcomingEntry({
    required this.title,
    required this.dateTime,
    required this.icon,
    required this.type,
    this.recurrence,
  });
}

class UpcomingScreen extends StatelessWidget {
  const UpcomingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheduleItems = context.watch<ScheduleItemController>().items;

    final tasks = context.watch<TaskController>().tasks;

    final List<UpcomingEntry> entries = [];

    for (final item in scheduleItems) {
      if (item.dateTime.isBefore(DateTime.now())) {
        continue;
      }
      entries.add(
        UpcomingEntry(
          title: item.title,
          dateTime: item.dateTime,
          icon: switch (item.type) {
            ScheduleItemType.reminder => Icons.notifications,
            ScheduleItemType.subscription => Icons.subscriptions,
            ScheduleItemType.personalEvent => Icons.event,
            ScheduleItemType.task => Icons.task,
          },
          type: item.type.name,
          recurrence: item.recurrenceType,
        ),
      );
    }

    for (final task in tasks) {
      if (task.dueDate == null) {
        continue;
      }

      if (task.dueDate!.isBefore(DateTime.now())) {
        continue;
      }
      if (task.deleted || task.isArchived) {
        continue;
      }

      entries.add(
        UpcomingEntry(
          title: task.title,
          dateTime: task.dueDate!,
          icon: Icons.task_alt,
          type: 'Task',
        ),
      );
    }

    entries.sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Scaffold(
      appBar: AppBar(title: const Text('Upcoming')),

      body: entries.isEmpty
          ? const Center(child: Text('No upcoming items'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Icon(entry.icon),

                    title: Text(entry.title),

                    subtitle: Text(
                      '${entry.type}'
                      '${entry.recurrence != null && entry.recurrence != 'none' ? ' • ↻ ${entry.recurrence}' : ''}'
                      ' • '
                      '${entry.dateTime.day}/${entry.dateTime.month}/${entry.dateTime.year} • '
                      '${entry.dateTime.hour.toString().padLeft(2, '0')}:'
                      '${entry.dateTime.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
