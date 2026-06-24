import 'package:cloud_firestore/cloud_firestore.dart';

String? bookingAvailabilityStatusForDate({
  required DateTime date,
  required Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> bookings,
  required Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> blocks,
  String? excludeBookingId,
}) {
  final dayStart = DateTime(date.year, date.month, date.day);
  final dayEnd = dayStart.add(const Duration(days: 1));

  for (final block in blocks) {
    if (_rangeTouchesDay(block.data(), dayStart, dayEnd)) {
      return 'unavailable';
    }
  }

  var hasPending = false;
  for (final booking in bookings) {
    if (booking.id == excludeBookingId) {
      continue;
    }
    final data = booking.data();
    final status = data['status'] as String?;
    if (!['pending', 'approved', 'picked_up', 'overdue'].contains(status)) {
      continue;
    }
    if (!_rangeTouchesDay(data, dayStart, dayEnd)) {
      continue;
    }
    if (status == 'pending') {
      hasPending = true;
    } else {
      return status;
    }
  }

  return hasPending ? 'pending' : null;
}

bool _rangeTouchesDay(
  Map<String, dynamic> data,
  DateTime dayStart,
  DateTime dayEnd,
) {
  final start = data['start_time'];
  final end = data['end_time'];
  if (start is! Timestamp || end is! Timestamp) {
    return false;
  }
  return start.toDate().isBefore(dayEnd) && end.toDate().isAfter(dayStart);
}
