import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';
import '../firestore_ids.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> ensureUserBootstrap({
    required String userId,
    required String displayName,
    String? email,
    String? phone,
    String? photoUrl,
    String authProvider = 'anonymous',
    String timezone = 'America/Chicago',
    String language = 'zh-TW',
  }) async {
    final now = FieldValue.serverTimestamp();
    final userRef = _firestore
        .collection(FirestoreCollections.users)
        .doc(userId);
    final profileRef = _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(userId);
    final statsRef = _firestore
        .collection(FirestoreCollections.userPublicStats)
        .doc(userId);

    final userDoc = await userRef.get();
    final profileDoc = await profileRef.get();
    final statsDoc = await statsRef.get();
    final defaultGroups = await _firestore
        .collection(FirestoreCollections.groups)
        .where('owner_user_id', isEqualTo: userId)
        .where('is_default', isEqualTo: true)
        .get();

    final batch = _firestore.batch();

    batch.set(userRef, {
      'id': userId,
      'email': email,
      if (!userDoc.exists) 'phone': phone,
      if (!userDoc.exists) 'username': null,
      'display_name': displayName,
      if (!userDoc.exists) 'avatar_url': photoUrl,
      if (!userDoc.exists) 'auth_provider': authProvider,
      if (!userDoc.exists) 'account_status': 'active',
      if (!userDoc.exists) 'default_location_text': null,
      if (!userDoc.exists) 'default_latitude': null,
      if (!userDoc.exists) 'default_longitude': null,
      if (!userDoc.exists) 'timezone': timezone,
      if (!userDoc.exists) 'language': language,
      'last_login_at': now,
      if (!userDoc.exists) 'created_at': now,
      'updated_at': now,
      if (!userDoc.exists) 'deleted_at': null,
    }, SetOptions(merge: true));

    if (!profileDoc.exists) {
      batch.set(profileRef, {
        'id': userId,
        'user_id': userId,
        'display_name': displayName,
        'email': email,
        'email_lower': email?.toLowerCase(),
        'avatar_url': photoUrl,
        'search_keywords': _searchKeywords(
          displayName: displayName,
          email: email,
        ),
        'bio': null,
        'city': null,
        'region': null,
        'country': null,
        'public_location_text': null,
        'preferred_contact_method': 'app',
        'response_time_label': null,
        'lending_preference': 'groups_only',
        'created_at': now,
        'updated_at': now,
      });
    } else {
      final existingAvatar = profileDoc.data()?['avatar_url'] as String?;
      batch.set(profileRef, {
        'display_name': displayName,
        'email': email,
        'email_lower': email?.toLowerCase(),
        if ((existingAvatar == null || existingAvatar.isEmpty) &&
            photoUrl != null)
          'avatar_url': photoUrl,
        'search_keywords': _searchKeywords(
          displayName: displayName,
          email: email,
        ),
        'updated_at': now,
      }, SetOptions(merge: true));
    }

    if (!statsDoc.exists) {
      batch.set(statsRef, {
        'id': userId,
        'user_id': userId,
        'items_listed_count': 0,
        'completed_lendings_count': 0,
        'completed_borrowings_count': 0,
        'average_lender_rating': null,
        'average_borrower_rating': null,
        'review_count': 0,
        'last_calculated_at': null,
        'updated_at': now,
      });
    }

    final existingDefaultTypes = defaultGroups.docs
        .map((doc) => doc.data()['group_type'])
        .whereType<String>()
        .toSet();

    final missingDefaultGroups = _defaultGroups.where(
      (group) => !existingDefaultTypes.contains(group.type),
    );

    if (missingDefaultGroups.isNotEmpty) {
      _addDefaultGroupsToBatch(
        batch: batch,
        userId: userId,
        now: now,
        groups: missingDefaultGroups,
      );
    }

    await batch.commit();
  }

  Future<void> createUserBootstrap({
    required String userId,
    required String displayName,
    String? email,
    String? phone,
    String authProvider = 'password',
    String timezone = 'America/Chicago',
    String language = 'zh-TW',
  }) {
    return ensureUserBootstrap(
      userId: userId,
      displayName: displayName,
      email: email,
      phone: phone,
      authProvider: authProvider,
      timezone: timezone,
      language: language,
    );
  }

  void _addDefaultGroupsToBatch({
    required WriteBatch batch,
    required String userId,
    required Object now,
    Iterable<_DefaultGroup>? groups,
  }) {
    for (final group in groups ?? _defaultGroups) {
      final groupRef = _firestore
          .collection(FirestoreCollections.groups)
          .doc(_defaultGroupId(userId: userId, groupType: group.type));
      final memberRef = _firestore
          .collection(FirestoreCollections.groupMembers)
          .doc(
            FirestoreIds.groupMember(
              groupId: groupRef.id,
              memberUserId: userId,
            ),
          );

      batch.set(groupRef, {
        'id': groupRef.id,
        'owner_user_id': userId,
        'name': group.name,
        'description': null,
        'group_type': group.type,
        'is_default': true,
        'created_at': now,
        'updated_at': now,
      });

      batch.set(memberRef, {
        'id': memberRef.id,
        'group_id': groupRef.id,
        'owner_user_id': userId,
        'member_user_id': userId,
        'role': 'owner',
        'status': 'active',
        'invited_at': null,
        'joined_at': now,
        'created_at': now,
      });
    }
  }

  static const _defaultGroups = [
    _DefaultGroup(name: 'Public', type: 'public'),
    _DefaultGroup(name: 'Family', type: 'family'),
    _DefaultGroup(name: 'Close Friends', type: 'close_friends'),
    _DefaultGroup(name: 'Friends', type: 'friends'),
  ];

  static String _defaultGroupId({
    required String userId,
    required String groupType,
  }) {
    return 'default_${userId}_$groupType';
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> searchUserProfiles(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) {
      return const Stream.empty();
    }

    return _firestore
        .collection(FirestoreCollections.userProfiles)
        .where('search_keywords', arrayContains: normalized)
        .limit(10)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchUserProfile(
    String userId,
  ) {
    return _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(userId)
        .snapshots();
  }

  Future<void> updateUserProfile({
    required String userId,
    required String displayName,
    String? bio,
    String? city,
    String? region,
    String? country,
    String? avatarUrl,
    String? publicLocationText,
    String preferredContactMethod = 'app',
    String lendingPreference = 'groups_only',
  }) async {
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(
        displayName,
        'displayName',
        'Display name cannot be empty.',
      );
    }

    final userRef = _firestore
        .collection(FirestoreCollections.users)
        .doc(userId);
    final profileRef = _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(userId);
    final profile = await profileRef.get();
    final email = profile.data()?['email'] as String?;
    final now = FieldValue.serverTimestamp();
    final data = {
      'display_name': trimmedName,
      'avatar_url': avatarUrl?.trim().isEmpty == true
          ? null
          : avatarUrl?.trim(),
      'bio': bio?.trim().isEmpty == true ? null : bio?.trim(),
      'city': city?.trim().isEmpty == true ? null : city?.trim(),
      'region': region?.trim().isEmpty == true ? null : region?.trim(),
      'country': country?.trim().isEmpty == true ? null : country?.trim(),
      'public_location_text': publicLocationText?.trim().isEmpty == true
          ? null
          : publicLocationText?.trim(),
      'preferred_contact_method': preferredContactMethod,
      'lending_preference': lendingPreference,
      'search_keywords': _searchKeywords(
        displayName: trimmedName,
        email: email,
      ),
      'updated_at': now,
    };

    final batch = _firestore.batch();
    batch.set(profileRef, data, SetOptions(merge: true));
    batch.set(userRef, {
      'display_name': trimmedName,
      'avatar_url': data['avatar_url'],
      'updated_at': now,
    }, SetOptions(merge: true));
    await batch.commit();
  }

  static List<String> _searchKeywords({
    required String displayName,
    required String? email,
  }) {
    final values = <String>{
      displayName.trim().toLowerCase(),
      if (email != null) email.trim().toLowerCase(),
      if (email != null) email.split('@').first.trim().toLowerCase(),
    }..removeWhere((value) => value.isEmpty);

    final keywords = <String>{};
    for (final value in values) {
      for (var i = 1; i <= value.length && i <= 30; i++) {
        keywords.add(value.substring(0, i));
      }
    }
    return keywords.toList()..sort();
  }
}

class _DefaultGroup {
  const _DefaultGroup({required this.name, required this.type});

  final String name;
  final String type;
}
