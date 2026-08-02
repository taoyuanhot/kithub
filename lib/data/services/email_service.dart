import 'package:cloud_firestore/cloud_firestore.dart';

import '../../app/app_version.dart';
import '../firestore_collections.dart';

class EmailService {
  EmailService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> queueFriendRequestEmail({
    required String senderUserId,
    required String addresseeUserId,
    required String requesterName,
  }) async {
    final addressee = await _userProfile(addresseeUserId);
    final addresseeEmail = _email(addressee);
    if (addresseeEmail == null) {
      return;
    }

    await _queueEmail(
      to: addresseeEmail,
      senderUserId: senderUserId,
      eventType: 'friend_request',
      subject: '$requesterName sent you a Kithub friend request',
      text: [
        '$requesterName wants to add you as a trusted friend on Kithub.',
        '',
        'Open Kithub to accept or reject this request.',
      ].join('\n'),
      context: {
        'requester_user_id': senderUserId,
        'addressee_user_id': addresseeUserId,
        'requester_name': requesterName,
      },
    );
  }

  Future<void> queueFriendAcceptedEmail({
    required String senderUserId,
    required String requesterUserId,
    required String accepterName,
  }) async {
    final requester = await _userProfile(requesterUserId);
    final requesterEmail = _email(requester);
    if (requesterEmail == null) {
      return;
    }

    await _queueEmail(
      to: requesterEmail,
      senderUserId: senderUserId,
      eventType: 'friend_accepted',
      subject: '$accepterName accepted your Kithub friend request',
      text: [
        '$accepterName accepted your friend request.',
        '',
        'Open Kithub to manage groups and shared gear.',
      ].join('\n'),
      context: {
        'requester_user_id': requesterUserId,
        'accepter_user_id': senderUserId,
        'accepter_name': accepterName,
      },
    );
  }

  Future<void> queueBookingRequestEmail({
    required String senderUserId,
    required String ownerUserId,
    required String borrowerName,
    required String itemTitle,
    required DateTime startTime,
    required DateTime endTime,
    required String bookingId,
    String? requestMessage,
  }) async {
    final owner = await _userProfile(ownerUserId);
    final ownerEmail = _email(owner);
    if (ownerEmail == null) {
      return;
    }

    await _queueEmail(
      to: ownerEmail,
      senderUserId: senderUserId,
      eventType: 'booking_request',
      subject: 'New borrow request for $itemTitle',
      text: [
        '$borrowerName requested to borrow "$itemTitle".',
        'Dates: ${_dateOnly(startTime)} to ${_dateOnly(endTime)}',
        if (requestMessage != null && requestMessage.trim().isNotEmpty)
          'Message: ${requestMessage.trim()}',
        '',
        'Open Kithub to approve or reject this request.',
      ].join('\n'),
      context: {
        'booking_id': bookingId,
        'item_title': itemTitle,
        'owner_user_id': ownerUserId,
        'borrower_name': borrowerName,
      },
    );
  }

  Future<void> queueBookingApprovedEmail({
    required String senderUserId,
    required String borrowerUserId,
    required String ownerName,
    required String itemTitle,
    required DateTime startTime,
    required DateTime endTime,
    required String bookingId,
  }) async {
    final borrower = await _userProfile(borrowerUserId);
    final borrowerEmail = _email(borrower);
    if (borrowerEmail == null) {
      return;
    }

    await _queueEmail(
      to: borrowerEmail,
      senderUserId: senderUserId,
      eventType: 'booking_approved',
      subject: 'Your Kithub booking was approved',
      text: [
        '$ownerName approved your request for "$itemTitle".',
        'Dates: ${_dateOnly(startTime)} to ${_dateOnly(endTime)}',
        '',
        'Open Kithub to coordinate pickup and manage the booking.',
      ].join('\n'),
      context: {
        'booking_id': bookingId,
        'item_title': itemTitle,
        'borrower_user_id': borrowerUserId,
        'owner_name': ownerName,
      },
    );
  }

  Future<void> queueBookingRejectedEmail({
    required String senderUserId,
    required String borrowerUserId,
    required String ownerName,
    required String itemTitle,
    required DateTime startTime,
    required DateTime endTime,
    required String bookingId,
  }) async {
    final borrower = await _userProfile(borrowerUserId);
    final borrowerEmail = _email(borrower);
    if (borrowerEmail == null) {
      return;
    }

    await _queueEmail(
      to: borrowerEmail,
      senderUserId: senderUserId,
      eventType: 'booking_rejected',
      subject: 'Your Kithub booking was rejected',
      text: [
        '$ownerName rejected your request for "$itemTitle".',
        'Dates: ${_dateOnly(startTime)} to ${_dateOnly(endTime)}',
        '',
        'Open Kithub to review the booking or choose another item.',
      ].join('\n'),
      context: {
        'booking_id': bookingId,
        'item_title': itemTitle,
        'borrower_user_id': borrowerUserId,
        'owner_name': ownerName,
      },
    );
  }

  Future<void> queueReportIssueEmail({
    required String reporterUserId,
    required String reporterName,
    required String reporterEmail,
    required String pageName,
    required String reportId,
    required String description,
    int attachmentCount = 0,
  }) {
    final to = reporterEmail.trim();
    if (to.isEmpty || to == 'No email') {
      return Future.value();
    }

    return _queueEmail(
      to: to,
      senderUserId: reporterUserId,
      eventType: 'report_issue',
      subject: 'We received your Kithub report',
      text: [
        'Hi $reporterName,',
        '',
        'We received your report and saved it for review.',
        'Page: $pageName',
        'Version: ${AppVersion.label}',
        'Report ID: $reportId',
        'Attachments: $attachmentCount',
        '',
        'Your message:',
        description.trim(),
      ].join('\n'),
      context: {
        'report_id': reportId,
        'page_name': pageName,
        'reporter_user_id': reporterUserId,
        'attachment_count': attachmentCount,
      },
    );
  }

  Future<Map<String, dynamic>?> _userProfile(String userId) async {
    final doc = await _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(userId)
        .get();
    return doc.data();
  }

  Future<void> _queueEmail({
    required String to,
    required String senderUserId,
    required String eventType,
    required String subject,
    required String text,
    required Map<String, dynamic> context,
  }) async {
    await _firestore.collection(FirestoreCollections.mail).add({
      'to': [to],
      'message': {'subject': subject, 'text': text},
      'kithub': {
        'sender_user_id': senderUserId,
        'event_type': eventType,
        'app_version': AppVersion.toMap(),
        'context': context,
      },
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  static String? _email(Map<String, dynamic>? data) {
    final email = data?['email'] as String?;
    final trimmed = email?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return null;
    }
    return trimmed;
  }

  static String _dateOnly(DateTime value) {
    final local = value.toLocal();
    final year = local.year.toString().padLeft(4, '0');
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
