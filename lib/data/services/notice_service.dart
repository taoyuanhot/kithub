import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';

class NoticeService {
  NoticeService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchNotices(String userId) {
    return _firestore
        .collection(FirestoreCollections.notices)
        .where('recipient_user_id', isEqualTo: userId)
        .where('deleted_at', isNull: true)
        .snapshots();
  }

  Stream<int> watchUnreadNoticeCount(String userId) {
    return watchNotices(userId).map(
      (snapshot) => snapshot.docs.where((doc) {
        return doc.data()['read_at'] == null;
      }).length,
    );
  }

  Future<String> createNotice({
    required String recipientUserId,
    required String actorUserId,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic> data = const {},
  }) async {
    final ref = _firestore.collection(FirestoreCollections.notices).doc();
    final now = FieldValue.serverTimestamp();
    await ref.set({
      'id': ref.id,
      'recipient_user_id': recipientUserId,
      'actor_user_id': actorUserId,
      'type': type,
      'title': title,
      'body': body,
      'data': data,
      'read_at': null,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });
    return ref.id;
  }

  Future<void> markRead(List<String> noticeIds, {required bool read}) async {
    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();
    for (final id in noticeIds) {
      batch.update(
        _firestore.collection(FirestoreCollections.notices).doc(id),
        {'read_at': read ? now : null, 'updated_at': now},
      );
    }
    await batch.commit();
  }

  Future<void> softDelete(List<String> noticeIds) async {
    final batch = _firestore.batch();
    final now = FieldValue.serverTimestamp();
    for (final id in noticeIds) {
      batch.update(
        _firestore.collection(FirestoreCollections.notices).doc(id),
        {'deleted_at': now, 'updated_at': now},
      );
    }
    await batch.commit();
  }
}
