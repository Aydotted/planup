class ConflictResult {
  final bool hasConflict;
  final dynamic conflictingItem;

  ConflictResult({required this.hasConflict, this.conflictingItem});
}

class ConflictService {
  static ConflictResult checkScheduleConflict(
    DateTime proposedDateTime,
    List items,
  ) {
    for (final item in items) {
      final itemDateTime = item.dateTime ?? item.dueDate;

      final minutes = itemDateTime.difference(proposedDateTime).inMinutes.abs();

      if (minutes <= 60) {
        return ConflictResult(hasConflict: true, conflictingItem: item);
      }
    }

    return ConflictResult(hasConflict: false);
  }
}
