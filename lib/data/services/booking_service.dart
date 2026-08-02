import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';
import 'email_service.dart';
import 'notice_service.dart';

class BookingService {
  BookingService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const blockingBookingStatuses = ['approved', 'picked_up', 'overdue'];

  Stream<QuerySnapshot<Map<String, dynamic>>> watchBorrowing(String userId) {
    return _firestore
        .collection(FirestoreCollections.itemBookings)
        .where('borrower_user_id', isEqualTo: userId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchLending(String userId) {
    return _firestore
        .collection(FirestoreCollections.itemBookings)
        .where('owner_user_id', isEqualTo: userId)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchBooking(
    String bookingId,
  ) {
    return _firestore
        .collection(FirestoreCollections.itemBookings)
        .doc(bookingId)
        .snapshots();
  }

  Future<String> requestBooking({
    required String itemId,
    required String ownerUserId,
    required String borrowerUserId,
    required DateTime startTime,
    required DateTime endTime,
    String? requestMessage,
    String? pickupLocation,
    String? returnLocation,
  }) async {
    if (!endTime.isAfter(startTime)) {
      throw ArgumentError.value(endTime, 'endTime', 'Must be after startTime.');
    }

    final hasConflict = await hasBookingConflict(
      itemId: itemId,
      startTime: startTime,
      endTime: endTime,
    );

    if (hasConflict) {
      throw StateError('The item is not available for the selected time.');
    }

    final bookingRef = _firestore
        .collection(FirestoreCollections.itemBookings)
        .doc();
    final now = FieldValue.serverTimestamp();

    await bookingRef.set({
      'id': bookingRef.id,
      'item_id': itemId,
      'owner_user_id': ownerUserId,
      'borrower_user_id': borrowerUserId,
      'start_time': Timestamp.fromDate(startTime),
      'end_time': Timestamp.fromDate(endTime),
      'status': 'pending',
      'request_message': requestMessage,
      'owner_note': null,
      'borrower_note': null,
      'pickup_location': pickupLocation,
      'return_location': returnLocation,
      'approved_at': null,
      'rejected_at': null,
      'cancelled_at': null,
      'picked_up_at': null,
      'returned_at': null,
      'overdue_at': null,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });

    final item = await _firestore
        .collection(FirestoreCollections.items)
        .doc(itemId)
        .get();
    final borrower = await _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(borrowerUserId)
        .get();
    final itemTitle = item.data()?['title'] as String? ?? 'your item';
    final borrowerName =
        borrower.data()?['display_name'] as String? ?? 'Someone';

    await NoticeService(firestore: _firestore).createNotice(
      recipientUserId: ownerUserId,
      actorUserId: borrowerUserId,
      type: 'booking_request',
      title: 'Borrow request',
      body:
          '$borrowerName requested "$itemTitle" from ${startTime.toLocal()} to ${endTime.toLocal()}.',
      data: {
        'booking_id': bookingRef.id,
        'item_id': itemId,
        'item_title': itemTitle,
        'borrower_name': borrowerName,
        'start_time': Timestamp.fromDate(startTime),
        'end_time': Timestamp.fromDate(endTime),
      },
    );

    try {
      await EmailService(firestore: _firestore).queueBookingRequestEmail(
        senderUserId: borrowerUserId,
        ownerUserId: ownerUserId,
        borrowerName: borrowerName,
        itemTitle: itemTitle,
        startTime: startTime,
        endTime: endTime,
        bookingId: bookingRef.id,
        requestMessage: requestMessage,
      );
    } catch (_) {
      // Email is best-effort. The booking request itself should still succeed.
    }

    return bookingRef.id;
  }

  Future<bool> hasBookingConflict({
    required String itemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  }) async {
    final bookings = await _firestore
        .collection(FirestoreCollections.itemBookings)
        .where('item_id', isEqualTo: itemId)
        .where('status', whereIn: blockingBookingStatuses)
        .get();

    for (final doc in bookings.docs) {
      if (doc.id == excludeBookingId) {
        continue;
      }
      final data = doc.data();
      final existingStart = (data['start_time'] as Timestamp).toDate();
      final existingEnd = (data['end_time'] as Timestamp).toDate();
      if (startTime.isBefore(existingEnd) && endTime.isAfter(existingStart)) {
        return true;
      }
    }

    final blocks = await _firestore
        .collection(FirestoreCollections.itemUnavailableBlocks)
        .where('item_id', isEqualTo: itemId)
        .get();

    for (final doc in blocks.docs) {
      final data = doc.data();
      final existingStart = (data['start_time'] as Timestamp).toDate();
      final existingEnd = (data['end_time'] as Timestamp).toDate();
      if (startTime.isBefore(existingEnd) && endTime.isAfter(existingStart)) {
        return true;
      }
    }

    return false;
  }

  Future<void> approveBooking(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'approved',
      timestampField: 'approved_at',
    );
  }

  Future<void> rejectBooking(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'rejected',
      timestampField: 'rejected_at',
    );
  }

  Future<void> cancelBooking(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'cancelled',
      timestampField: 'cancelled_at',
    );
  }

  Future<void> markPickedUp(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'picked_up',
      timestampField: 'picked_up_at',
    );
  }

  Future<void> markReturned(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'returned',
      timestampField: 'returned_at',
    );
  }

  Future<void> markPending(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'pending',
      timestampField: 'updated_at',
    );
  }

  Future<void> revertToApproved(String bookingId) {
    return _updateBookingStatus(
      bookingId: bookingId,
      status: 'approved',
      timestampField: 'updated_at',
    );
  }

  Future<void> updateBookingTime({
    required String bookingId,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    if (!endTime.isAfter(startTime)) {
      throw ArgumentError.value(endTime, 'endTime', 'Must be after startTime.');
    }

    final bookingRef = _firestore
        .collection(FirestoreCollections.itemBookings)
        .doc(bookingId);
    final booking = await bookingRef.get();
    final data = booking.data();
    final itemId = data?['item_id'] as String?;
    final status = data?['status'] as String?;
    if (itemId == null || itemId.isEmpty) {
      throw StateError('Booking item is missing.');
    }
    if (status != 'pending') {
      throw StateError('Dates cannot be changed after this booking is closed.');
    }

    final hasConflict = await hasBookingConflict(
      itemId: itemId,
      startTime: startTime,
      endTime: endTime,
      excludeBookingId: bookingId,
    );
    if (hasConflict) {
      throw StateError('The item is not available for the selected time.');
    }

    await bookingRef.update({
      'start_time': Timestamp.fromDate(startTime),
      'end_time': Timestamp.fromDate(endTime),
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _updateBookingStatus({
    required String bookingId,
    required String status,
    required String timestampField,
  }) async {
    final bookingRef = _firestore
        .collection(FirestoreCollections.itemBookings)
        .doc(bookingId);
    final booking = await bookingRef.get();
    final data = booking.data();
    final now = FieldValue.serverTimestamp();
    await bookingRef.update({
      'status': status,
      timestampField: now,
      'updated_at': now,
    });

    if (data == null) {
      return;
    }
    final borrowerUserId = data['borrower_user_id'] as String?;
    final ownerUserId = data['owner_user_id'] as String?;
    if (borrowerUserId == null || ownerUserId == null) {
      return;
    }
    if (['approved', 'rejected', 'picked_up', 'returned'].contains(status)) {
      final itemId = data['item_id'] as String?;
      final item = itemId == null
          ? null
          : await _firestore
                .collection(FirestoreCollections.items)
                .doc(itemId)
                .get();
      final itemTitle = item?.data()?['title'] as String? ?? 'your booking';
      await NoticeService(firestore: _firestore).createNotice(
        recipientUserId: borrowerUserId,
        actorUserId: ownerUserId,
        type: 'booking_$status',
        title: 'Booking $status',
        body: 'The owner changed "$itemTitle" to $status.',
        data: {
          'booking_id': bookingId,
          'item_id': itemId,
          'item_title': itemTitle,
        },
      );

      if (status == 'approved' || status == 'rejected') {
        try {
          final owner = await _firestore
              .collection(FirestoreCollections.userProfiles)
              .doc(ownerUserId)
              .get();
          final ownerName =
              owner.data()?['display_name'] as String? ?? 'The owner';
          final startTime = (data['start_time'] as Timestamp?)?.toDate();
          final endTime = (data['end_time'] as Timestamp?)?.toDate();
          if (startTime != null && endTime != null) {
            final emailService = EmailService(firestore: _firestore);
            if (status == 'approved') {
              await emailService.queueBookingApprovedEmail(
                senderUserId: ownerUserId,
                borrowerUserId: borrowerUserId,
                ownerName: ownerName,
                itemTitle: itemTitle,
                startTime: startTime,
                endTime: endTime,
                bookingId: bookingId,
              );
            } else {
              await emailService.queueBookingRejectedEmail(
                senderUserId: ownerUserId,
                borrowerUserId: borrowerUserId,
                ownerName: ownerName,
                itemTitle: itemTitle,
                startTime: startTime,
                endTime: endTime,
                bookingId: bookingId,
              );
            }
          }
        } catch (_) {
          // Email is best-effort. The status update itself should still succeed.
        }
      }
    }
  }
}
