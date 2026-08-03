import 'package:cloud_firestore/cloud_firestore.dart';

import '../../app/app_version.dart';
import '../firestore_collections.dart';

class ReportIssueService {
  ReportIssueService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  String newReportId() =>
      _firestore.collection(FirestoreCollections.reportIssues).doc().id;

  Future<String> createReport({
    required String userId,
    required String pageName,
    required String description,
    String? reportId,
    List<Map<String, dynamic>> attachments = const [],
    Map<String, dynamic>? contextData,
  }) async {
    final text = description.trim();
    if (text.isEmpty) {
      throw ArgumentError.value(description, 'description', 'Issue is empty.');
    }

    final user = await _firestore
        .collection(FirestoreCollections.users)
        .doc(userId)
        .get();
    final profile = await _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(userId)
        .get();
    final ref = _firestore
        .collection(FirestoreCollections.reportIssues)
        .doc(reportId);

    await ref.set({
      'id': ref.id,
      'reporter_user_id': userId,
      'page_name': pageName,
      'app_version': AppVersion.toMap(),
      'description': text,
      'attachments': attachments,
      'context_data': contextData ?? const {},
      'user_data': user.data() ?? const {},
      'user_profile_data': profile.data() ?? const {},
      'status': 'open',
      'isReplied': false,
      'isFixed': false,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'deleted_at': null,
    });

    return ref.id;
  }
}
