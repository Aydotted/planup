import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

import 'schedule_items_screen.dart';
import '../controllers/schedule_item_controller.dart';
import '../../domain/entities/schedule_item.dart';

import '../../../../shared/services/error_logger.dart';
import '../../../../shared/services/conflict_service.dart';

class AddScheduleItemScreen extends StatefulWidget {
  final DateTime? prefilledDate;

  final ScheduleItem? existingItem;

  const AddScheduleItemScreen({
    super.key,
    this.prefilledDate,
    this.existingItem,
  });

  @override
  State<AddScheduleItemScreen> createState() => _AddScheduleItemScreenState();
}

class _AddScheduleItemScreenState extends State<AddScheduleItemScreen> {
  final TextEditingController providerController = TextEditingController();

  final TextEditingController costController = TextEditingController();

  final TextEditingController titleController = TextEditingController();

  final TextEditingController notesController = TextEditingController();

  DateTime selectedDate = DateTime.now();

  TimeOfDay selectedTime = TimeOfDay.now();

  bool notificationsEnabled = true;

  bool recurring = false;

  String recurrenceType = 'none';

  int reminderMinutesBefore = 30;

  String selectedType = 'Reminder';

  final List<String> itemTypes = ['Reminder', 'Subscription', 'Personal Event'];

  Future<void> saveItem() async {
    if (titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please enter a title')));
      return;
    }

    final proposedDateTime = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
      selectedTime.hour,
      selectedTime.minute,
    );

    final scheduleItems = context.read<ScheduleItemController>().items;

    debugPrint('checking ${scheduleItems.length} schedule items');

    debugPrint('CHECKING CONFLICTS');

    ScheduleItem? conflictingItem;

    bool hasConflict = false;

    if (widget.existingItem == null && selectedType != 'Subscription') {
      final result = ConflictService.checkScheduleConflict(
        proposedDateTime,
        scheduleItems,
      );

      hasConflict = result.hasConflict;

      conflictingItem = result.conflictingItem;
    }

    if (hasConflict) {
      debugPrint('CONFLICT DETECTED');

      final proceed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Potential Clash Detected'),

          content: Text(
            'Existing ${conflictingItem?.type.name}:\n'
            '${conflictingItem?.title}\n'
            '${conflictingItem?.dateTime.hour.toString().padLeft(2, '0')}:'
            '${conflictingItem?.dateTime.minute.toString().padLeft(2, '0')}\n\n'
            'New $selectedType:\n'
            '${titleController.text.trim()}\n'
            '${selectedTime.hour.toString().padLeft(2, '0')}:'
            '${selectedTime.minute.toString().padLeft(2, '0')}',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Create Anyway'),
            ),
          ],
        ),
      );

      if (proceed != true) {
        return;
      }
    }

    String? recurrenceSeriesId = widget.existingItem?.recurrenceSeriesId;

    if (recurrenceSeriesId == null && recurring) {
      recurrenceSeriesId = DateTime.now().millisecondsSinceEpoch.toString();
    }

    final item = ScheduleItem(
      recurring: recurring,

      recurrenceType: recurrenceType,

      recurrenceSeriesId: recurrenceSeriesId,

      notificationsEnabled: notificationsEnabled,

      reminderMinutesBefore: reminderMinutesBefore,

      id:
          widget.existingItem?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      type: ScheduleItemType.values.firstWhere(
        (type) =>
            type.name.toLowerCase() ==
            selectedType.replaceAll(' ', '').toLowerCase(),
      ),
      title: titleController.text.trim(),
      notes: notesController.text.trim(),
      subtype: '',
      completed: false,
      dateTime: DateTime(
        selectedDate.year,
        selectedDate.month,
        selectedDate.day,
        selectedTime.hour,
        selectedTime.minute,
      ),
    );

    if (widget.existingItem != null) {
      bool updateEntireSeries = false;

      if (widget.existingItem!.recurring == true &&
          widget.existingItem!.recurrenceSeriesId != null) {
        updateEntireSeries =
            await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Update Recurring Item'),
                content: const Text(
                  'Would you like to update only this item or the entire series?',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context, false);
                    },
                    child: const Text('This Item Only'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, true);
                    },
                    child: const Text('Entire Series'),
                  ),
                ],
              ),
            ) ??
            false;
      }

      if (updateEntireSeries) {
        await context.read<ScheduleItemController>().updateSeries(item);
      } else {
        await context.read<ScheduleItemController>().updateItem(item);
      }

      ErrorLogger.logCustom(
        'Schedule item updated',
        error: Exception(
          'Type: ${item.type.name}, '
          'Title: ${item.title}',
        ),
      );
    } else {
      await context.read<ScheduleItemController>().addItem(item);

      ErrorLogger.logCustom(
        'Schedule item created',
        error: Exception(
          'Type: ${item.type.name}, '
          'Title: ${item.title}',
        ),
      );
    }

    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();

    selectedDate = widget.prefilledDate ?? DateTime.now();

    if (widget.existingItem != null) {
      switch (widget.existingItem!.type) {
        case ScheduleItemType.task: //Legacy support for old scheduleitem tasks
          selectedType = 'Reminder';
          break;

        case ScheduleItemType.reminder:
          selectedType = 'Reminder';
          break;

        case ScheduleItemType.subscription:
          selectedType = 'Subscription';
          break;

        case ScheduleItemType.personalEvent:
          selectedType = 'Personal Event';
          break;
      }

      notificationsEnabled = widget.existingItem!.notificationsEnabled;

      reminderMinutesBefore = widget.existingItem!.reminderMinutesBefore;

      recurring = widget.existingItem!.recurring ?? false;

      recurrenceType = widget.existingItem!.recurrenceType ?? 'none';

      titleController.text = widget.existingItem!.title;

      notesController.text = widget.existingItem!.notes;

      selectedDate = widget.existingItem!.dateTime;

      selectedTime = TimeOfDay(
        hour: widget.existingItem!.dateTime.hour,
        minute: widget.existingItem!.dateTime.minute,
      );
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedule Item'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ScheduleItemsScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              initialValue: selectedType,
              decoration: const InputDecoration(
                labelText: 'Item Type',
                border: OutlineInputBorder(),
              ),
              items: itemTypes.map((item) {
                return DropdownMenuItem(value: item, child: Text(item));
              }).toList(),
              onChanged: (value) {
                if (value == null) return;

                setState(() {
                  selectedType = value;
                });
              },
            ),

            const SizedBox(height: 20),

            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'Enter a title',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            if (selectedType == 'Task') ...[
              TextField(
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
            ],

            if (selectedType == 'Reminder') ...[
              DropdownButtonFormField<String>(
                initialValue: recurrenceType == 'none'
                    ? 'Never'
                    : recurrenceType[0].toUpperCase() +
                          recurrenceType.substring(1),

                decoration: const InputDecoration(
                  labelText: 'Repeat',
                  border: OutlineInputBorder(),
                ),

                items: const [
                  DropdownMenuItem(value: 'Never', child: Text('Never')),
                  DropdownMenuItem(value: 'Daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
                  DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  setState(() {
                    if (value == 'Never') {
                      recurring = false;
                      recurrenceType = 'none';
                    } else {
                      recurring = true;
                      recurrenceType = value.toLowerCase();
                    }
                  });
                },
              ),
            ],

            if (selectedType == 'Subscription') ...[
              TextField(
                controller: providerController,
                decoration: const InputDecoration(
                  labelText: 'Provider',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),

              TextField(
                controller: costController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Cost (Optional)',
                  prefixText: '£ ',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),

              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Renewal Frequency',
                  border: OutlineInputBorder(),
                ),

                initialValue: 'Monthly',

                items: const [
                  DropdownMenuItem(value: 'Monthly', child: Text('Monthly')),
                  DropdownMenuItem(value: 'Yearly', child: Text('Yearly')),
                ],

                onChanged: (_) {},
              ),
            ],

            if (selectedType == 'Personal Event') ...[
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Location',
                  border: OutlineInputBorder(),
                ),
              ),
            ],

            const SizedBox(height: 20),

            ListTile(
              title: Text(
                selectedType == 'Subscription' ? 'Renewal Date' : 'Date',
              ),
              subtitle: Text(
                '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
              ),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final pickedDate = await showDatePicker(
                  context: context,
                  initialDate: selectedDate,
                  firstDate: DateTime.now(),
                  lastDate: DateTime(2100),
                );

                if (pickedDate != null) {
                  setState(() {
                    selectedDate = pickedDate;
                  });
                }
              },
            ),

            ListTile(
              title: Text(
                selectedType == 'Subscription' ? 'Renewal Time' : 'Time',
              ),
              subtitle: Text(selectedTime.format(context)),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final pickedTime = await showTimePicker(
                  context: context,
                  initialTime: selectedTime,
                );

                if (pickedTime != null) {
                  setState(() {
                    selectedTime = pickedTime;
                  });
                }
              },
            ),

            const SizedBox(height: 24),

            if (selectedType != 'Subscription') ...[
              SwitchListTile(
                title: const Text('Enable Notifications'),
                value: notificationsEnabled,
                onChanged: (value) {
                  setState(() {
                    notificationsEnabled = value;
                  });
                },
              ),

              DropdownButtonFormField<int>(
                initialValue: reminderMinutesBefore,
                decoration: const InputDecoration(labelText: 'Reminder Before'),
                items: const [
                  DropdownMenuItem(value: 15, child: Text('15 minutes')),
                  DropdownMenuItem(value: 30, child: Text('30 minutes')),
                  DropdownMenuItem(value: 60, child: Text('1 hour')),
                  DropdownMenuItem(value: 90, child: Text('1 hour 30 minutes')),
                  DropdownMenuItem(value: 120, child: Text('2 hours')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    reminderMinutesBefore = value;
                  });
                },
              ),
            ],

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saveItem,
                child: Text('Save $selectedType'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
