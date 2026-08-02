import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';
import 'email_service.dart';
import 'group_service.dart';
import 'item_service.dart';
import 'notice_service.dart';

class FriendService {
  FriendService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchFriendships(String userId) {
    return _firestore
        .collection(FirestoreCollections.friendships)
        .where('user_ids', arrayContains: userId)
        .snapshots();
  }

  Future<void> requestFriend({
    required String currentUserId,
    required String friendUserId,
  }) async {
    if (currentUserId == friendUserId) {
      throw ArgumentError.value(
        friendUserId,
        'friendUserId',
        'Cannot add yourself.',
      );
    }

    final sorted = [currentUserId, friendUserId]..sort();
    final friendshipId = '${sorted[0]}_${sorted[1]}';
    final now = FieldValue.serverTimestamp();
    final friendshipRef = _firestore
        .collection(FirestoreCollections.friendships)
        .doc(friendshipId);
    final existing = await friendshipRef.get();
    final existingStatus = existing.data()?['status'] as String?;
    if (existingStatus == 'active') {
      throw StateError('This user is already in your friend list.');
    }
    if (existingStatus == 'pending') {
      throw StateError('A friend request is already pending.');
    }

    await friendshipRef.set({
      'id': friendshipId,
      'user_ids': sorted,
      'requester_user_id': currentUserId,
      'addressee_user_id': friendUserId,
      'status': 'pending',
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    }, SetOptions(merge: true));

    await NoticeService(firestore: _firestore).createNotice(
      recipientUserId: friendUserId,
      actorUserId: currentUserId,
      type: 'friend_request',
      title: 'Friend request',
      body: 'Someone wants to add you as a trusted friend.',
      data: {'friendship_id': friendshipId, 'requester_user_id': currentUserId},
    );

    try {
      final requester = await _firestore
          .collection(FirestoreCollections.userProfiles)
          .doc(currentUserId)
          .get();
      final requesterName =
          requester.data()?['display_name'] as String? ?? 'Someone';
      await EmailService(firestore: _firestore).queueFriendRequestEmail(
        senderUserId: currentUserId,
        addresseeUserId: friendUserId,
        requesterName: requesterName,
      );
    } catch (_) {
      // Email is best-effort. The friend request itself should still succeed.
    }
  }

  Future<void> addFriend({
    required String currentUserId,
    required String friendUserId,
  }) {
    return requestFriend(
      currentUserId: currentUserId,
      friendUserId: friendUserId,
    );
  }

  Future<void> acceptFriendRequest({
    required String currentUserId,
    required String requesterUserId,
  }) async {
    final sorted = [currentUserId, requesterUserId]..sort();
    final friendshipId = '${sorted[0]}_${sorted[1]}';
    final friendshipRef = _firestore
        .collection(FirestoreCollections.friendships)
        .doc(friendshipId);
    final friendship = await friendshipRef.get();
    if (friendship.data()?['addressee_user_id'] != currentUserId) {
      throw StateError('Only the addressee can accept this friend request.');
    }

    await friendshipRef.update({
      'status': 'active',
      'accepted_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'deleted_at': null,
    });

    final groupService = GroupService(firestore: _firestore);
    await groupService.addMemberToDefaultFriendsGroup(
      ownerUserId: currentUserId,
      memberUserId: requesterUserId,
    );
    await groupService.addMemberToDefaultFriendsGroup(
      ownerUserId: requesterUserId,
      memberUserId: currentUserId,
    );
    await ItemService(
      firestore: _firestore,
    ).refreshVisibilityForOwner(currentUserId);
    await ItemService(
      firestore: _firestore,
    ).refreshVisibilityForOwner(requesterUserId);
    final accepter = await _firestore
        .collection(FirestoreCollections.userProfiles)
        .doc(currentUserId)
        .get();
    final accepterName =
        accepter.data()?['display_name'] as String? ?? 'Your friend';
    await NoticeService(firestore: _firestore).createNotice(
      recipientUserId: requesterUserId,
      actorUserId: currentUserId,
      type: 'friend_accepted',
      title: 'Friend request accepted',
      body: '$accepterName accepted your friend request.',
      data: {'friendship_id': friendshipId, 'friend_user_id': currentUserId},
    );

    try {
      await EmailService(firestore: _firestore).queueFriendAcceptedEmail(
        senderUserId: currentUserId,
        requesterUserId: requesterUserId,
        accepterName: accepterName,
      );
    } catch (_) {
      // Email is best-effort. The accept action itself should still succeed.
    }
  }

  Future<void> rejectFriendRequest({
    required String currentUserId,
    required String requesterUserId,
  }) async {
    final sorted = [currentUserId, requesterUserId]..sort();
    final friendshipId = '${sorted[0]}_${sorted[1]}';
    await _firestore
        .collection(FirestoreCollections.friendships)
        .doc(friendshipId)
        .update({
          'status': 'rejected',
          'updated_at': FieldValue.serverTimestamp(),
          'deleted_at': FieldValue.serverTimestamp(),
        });
  }

  Future<void> removeFriend({
    required String currentUserId,
    required String friendUserId,
  }) async {
    final sorted = [currentUserId, friendUserId]..sort();
    final friendshipId = '${sorted[0]}_${sorted[1]}';
    await _firestore
        .collection(FirestoreCollections.friendships)
        .doc(friendshipId)
        .update({
          'status': 'removed',
          'updated_at': FieldValue.serverTimestamp(),
          'deleted_at': FieldValue.serverTimestamp(),
        });

    await GroupService(firestore: _firestore).removeMemberFromAllOwnedGroups(
      ownerUserId: currentUserId,
      memberUserId: friendUserId,
    );
    await ItemService(
      firestore: _firestore,
    ).refreshVisibilityForOwner(currentUserId);
  }
}
