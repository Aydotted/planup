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
      DateTime? itemDateTime;

      try {
        itemDateTime = item.dateTime;
      } catch (_) {
        itemDateTime = item.dueDate;
      }

      if (itemDateTime == null) {
        continue;
      }

      final minutes = itemDateTime.difference(proposedDateTime).inMinutes.abs();

      if (minutes <= 60) {
        return ConflictResult(hasConflict: true, conflictingItem: item);
      }
    }
    return ConflictResult(hasConflict: false);
  }
}
