import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';
import '../firestore_ids.dart';
import 'item_service.dart';

class GroupService {
  GroupService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOwnedGroups(String userId) {
    return _firestore
        .collection(FirestoreCollections.groups)
        .where('owner_user_id', isEqualTo: userId)
        .snapshots();
  }

  Future<List<String>> groupNamesByIds({
    required String ownerUserId,
    required List<String> groupIds,
  }) async {
    if (groupIds.isEmpty) {
      return const [];
    }

    final uniqueIds = groupIds.toSet().toList();
    final names = <String>[];
    for (final groupId in uniqueIds) {
      final doc = await _firestore
          .collection(FirestoreCollections.groups)
          .doc(groupId)
          .get();
      final data = doc.data();
      if (data == null || data['owner_user_id'] != ownerUserId) {
        continue;
      }
      final name = data['name'] as String?;
      if (name != null && name.trim().isNotEmpty) {
        names.add(name.trim());
      }
    }
    return names;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchGroupMembers({
    required String groupId,
    required String ownerUserId,
  }) {
    return _firestore
        .collection(FirestoreCollections.groupMembers)
        .where('group_id', isEqualTo: groupId)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOwnedMembershipsForMember({
    required String ownerUserId,
    required String memberUserId,
  }) {
    return _firestore
        .collection(FirestoreCollections.groupMembers)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .where('member_user_id', isEqualTo: memberUserId)
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMembershipsForMember(
    String memberUserId,
  ) {
    return _firestore
        .collection(FirestoreCollections.groupMembers)
        .where('member_user_id', isEqualTo: memberUserId)
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  Future<String> createGroup({
    required String ownerUserId,
    required String name,
    String groupType = 'custom',
    String? description,
  }) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Group name cannot be empty.');
    }

    final groupRef = _firestore.collection(FirestoreCollections.groups).doc();
    final memberRef = _firestore
        .collection(FirestoreCollections.groupMembers)
        .doc(
          FirestoreIds.groupMember(
            groupId: groupRef.id,
            memberUserId: ownerUserId,
          ),
        );
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();

    batch.set(groupRef, {
      'id': groupRef.id,
      'owner_user_id': ownerUserId,
      'name': trimmedName,
      'description': description,
      'group_type': groupType,
      'is_default': false,
      'created_at': now,
      'updated_at': now,
    });

    batch.set(memberRef, {
      'id': memberRef.id,
      'group_id': groupRef.id,
      'owner_user_id': ownerUserId,
      'member_user_id': ownerUserId,
      'role': 'owner',
      'status': 'active',
      'invited_at': null,
      'joined_at': now,
      'created_at': now,
    });

    await batch.commit();
    return groupRef.id;
  }

  Future<void> renameGroup({required String groupId, required String name}) {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      throw ArgumentError.value(name, 'name', 'Group name cannot be empty.');
    }

    return _firestore.runTransaction((transaction) async {
      final groupRef = _firestore
          .collection(FirestoreCollections.groups)
          .doc(groupId);
      final group = await transaction.get(groupRef);
      if (group.data()?['group_type'] == 'public') {
        throw StateError('Public group cannot be renamed.');
      }
      transaction.update(groupRef, {
        'name': trimmedName,
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> addMemberToGroup({
    required String ownerUserId,
    required String groupId,
    required String memberUserId,
  }) async {
    final memberRef = _firestore
        .collection(FirestoreCollections.groupMembers)
        .doc(
          FirestoreIds.groupMember(
            groupId: groupId,
            memberUserId: memberUserId,
          ),
        );

    final now = FieldValue.serverTimestamp();
    await memberRef.set({
      'id': memberRef.id,
      'group_id': groupId,
      'owner_user_id': ownerUserId,
      'member_user_id': memberUserId,
      'role': memberUserId == ownerUserId ? 'owner' : 'member',
      'status': 'active',
      'invited_at': null,
      'joined_at': now,
      'created_at': now,
    }, SetOptions(merge: true));
    await ItemService(
      firestore: _firestore,
    ).refreshVisibilityForOwner(ownerUserId);
  }

  Future<void> addMemberToDefaultFriendsGroup({
    required String ownerUserId,
    required String memberUserId,
  }) async {
    final groups = await _firestore
        .collection(FirestoreCollections.groups)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .where('group_type', isEqualTo: 'friends')
        .limit(1)
        .get();
    if (groups.docs.isEmpty) {
      return;
    }
    await addMemberToGroup(
      ownerUserId: ownerUserId,
      groupId: groups.docs.first.id,
      memberUserId: memberUserId,
    );
  }

  Future<void> removeMemberFromGroup({
    required String groupId,
    required String memberUserId,
  }) async {
    final memberRef = _firestore
        .collection(FirestoreCollections.groupMembers)
        .doc(
          FirestoreIds.groupMember(
            groupId: groupId,
            memberUserId: memberUserId,
          ),
        );
    final member = await memberRef.get();
    final ownerUserId = member.data()?['owner_user_id'] as String?;
    await memberRef.update({
      'status': 'removed',
      'updated_at': FieldValue.serverTimestamp(),
    });
    if (ownerUserId != null) {
      await ItemService(
        firestore: _firestore,
      ).refreshVisibilityForOwner(ownerUserId);
    }
  }

  Future<void> removeMemberFromAllOwnedGroups({
    required String ownerUserId,
    required String memberUserId,
  }) async {
    if (ownerUserId == memberUserId) {
      return;
    }

    final memberships = await _firestore
        .collection(FirestoreCollections.groupMembers)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .where('member_user_id', isEqualTo: memberUserId)
        .where('status', isEqualTo: 'active')
        .get();

    final batch = _firestore.batch();
    for (final membership in memberships.docs) {
      batch.update(membership.reference, {
        'status': 'removed',
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    await ItemService(
      firestore: _firestore,
    ).refreshVisibilityForOwner(ownerUserId);
  }

  Future<void> deleteGroup({
    required String ownerUserId,
    required String groupId,
  }) async {
    final groupRef = _firestore
        .collection(FirestoreCollections.groups)
        .doc(groupId);
    final group = await groupRef.get();
    if (group.data()?['group_type'] == 'public') {
      throw StateError('Public group cannot be deleted.');
    }
    final members = await _firestore
        .collection(FirestoreCollections.groupMembers)
        .where('group_id', isEqualTo: groupId)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .get();
    final visibilityRecords = await _firestore
        .collection(FirestoreCollections.itemVisibilityGroups)
        .where('group_id', isEqualTo: groupId)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .get();

    final batch = _firestore.batch();
    for (final member in members.docs) {
      batch.delete(member.reference);
    }
    for (final visibility in visibilityRecords.docs) {
      batch.delete(visibility.reference);
    }
    batch.delete(groupRef);

    await batch.commit();
    await ItemService(
      firestore: _firestore,
    ).refreshVisibilityForOwner(ownerUserId);
  }
}
