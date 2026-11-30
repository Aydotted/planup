import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/schedule_item_controller.dart';
import '../../domain/entities/schedule_item.dart';

class UpcomingScreen extends StatelessWidget {
  const UpcomingScreen({super.key});

  String _formatType(ScheduleItemType type) {
    switch (type) {
      case ScheduleItemType.task:
        return 'Task';

      case ScheduleItemType.reminder:
        return 'Reminder';

      case ScheduleItemType.subscription:
        return 'Subscription';

      case ScheduleItemType.personalEvent:
        return 'Personal Event';
    }
  }

  IconData _getIcon(ScheduleItemType type) {
    switch (type) {
      case ScheduleItemType.task:
        return Icons.task;

      case ScheduleItemType.reminder:
        return Icons.notifications;

      case ScheduleItemType.subscription:
        return Icons.subscriptions;

      case ScheduleItemType.personalEvent:
        return Icons.event;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = context.watch<ScheduleItemController>().items.toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    return Scaffold(
      appBar: AppBar(title: const Text('Upcoming')),

      body: items.isEmpty
          ? const Center(child: Text('No upcoming items'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: Icon(_getIcon(item.type)),

                    title: Text(
                      item.title.isEmpty ? _formatType(item.type) : item.title,
                    ),

                    subtitle: Text(
                      '${_formatType(item.type)} • '
                      '${item.dateTime.day}/${item.dateTime.month}/${item.dateTime.year} • '
                      '${item.dateTime.hour.toString().padLeft(2, '0')}:'
                      '${item.dateTime.minute.toString().padLeft(2, '0')}',
                    ),
                  ),
                );
              },
            ),
    );
  }
}
