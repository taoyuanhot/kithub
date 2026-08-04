import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';
import '../firestore_ids.dart';

class ItemService {
  ItemService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchVisibleItems(String userId) {
    return _firestore
        .collection(FirestoreCollections.items)
        .where('visible_user_ids', arrayContains: userId)
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchActiveItems() {
    return _firestore
        .collection(FirestoreCollections.items)
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPublicItems() {
    return _firestore
        .collection(FirestoreCollections.items)
        .where('visibility_mode', isEqualTo: 'public')
        .where('status', isEqualTo: 'active')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchMyItems(String ownerUserId) {
    return _firestore
        .collection(FirestoreCollections.items)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .where('status', whereIn: ['active', 'paused'])
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchItem(String itemId) {
    return _firestore
        .collection(FirestoreCollections.items)
        .doc(itemId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchItemBookings(String itemId) {
    return _firestore
        .collection(FirestoreCollections.itemBookings)
        .where('item_id', isEqualTo: itemId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchItemImages(String itemId) {
    return _firestore
        .collection(FirestoreCollections.itemImages)
        .where('item_id', isEqualTo: itemId)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchItemUnavailableBlocks(
    String itemId,
  ) {
    return _firestore
        .collection(FirestoreCollections.itemUnavailableBlocks)
        .where('item_id', isEqualTo: itemId)
        .snapshots();
  }

  Future<Set<String>> getItemVisibilityGroupIds(String itemId) async {
    final snapshot = await _firestore
        .collection(FirestoreCollections.itemVisibilityGroups)
        .where('item_id', isEqualTo: itemId)
        .get();

    return snapshot.docs
        .map((doc) => doc.data()['group_id'] as String?)
        .whereType<String>()
        .toSet();
  }

  Future<String> createItem({
    required String ownerUserId,
    required String title,
    required String category,
    String? description,
    String? subcategory,
    int? googleProductCategoryId,
    String? googleProductCategoryPath,
    String? brand,
    String? model,
    String? sizeLabel,
    String condition = 'good',
    num? estimatedValue,
    String? replacementNote,
    String? addressId,
    String? locationText,
    num? latitude,
    num? longitude,
    String? publicLocationText,
    String? coverImageUrl,
    String visibilityMode = 'groups',
    List<String> visibleGroupIds = const [],
    String? borrowPolicy,
    String? pickupInstruction,
    String? returnInstruction,
    int minBookingHours = 1,
    int maxBookingDays = 14,
  }) async {
    final itemRef = _firestore.collection(FirestoreCollections.items).doc();
    final now = FieldValue.serverTimestamp();
    final publicVisible = await _hasPublicGroup(visibleGroupIds);
    final visibleUserIds = await _resolveVisibleUserIds(
      ownerUserId: ownerUserId,
      groupIds: visibleGroupIds,
    );
    final batch = _firestore.batch();

    batch.set(itemRef, {
      'id': itemRef.id,
      'owner_user_id': ownerUserId,
      'title': title,
      'description': description,
      'category': category,
      'subcategory': subcategory,
      'google_product_category_id': googleProductCategoryId,
      'google_product_category_path': googleProductCategoryPath,
      'brand': brand,
      'model': model,
      'size_label': sizeLabel,
      'condition': condition,
      'estimated_value': estimatedValue,
      'replacement_note': replacementNote,
      'address_id': addressId,
      'location_text': locationText,
      'latitude': latitude,
      'longitude': longitude,
      'public_location_text':
          publicLocationText ?? _publicLocationText(locationText),
      'public_latitude': _blurCoordinate(latitude),
      'public_longitude': _blurCoordinate(longitude),
      'cover_image_url': coverImageUrl,
      'status': 'active',
      'visibility_mode': publicVisible ? 'public' : visibilityMode,
      'visible_group_ids': visibleGroupIds,
      'visible_user_ids': visibleUserIds.toList(),
      'borrow_policy': borrowPolicy,
      'pickup_instruction': pickupInstruction,
      'return_instruction': returnInstruction,
      'min_booking_hours': minBookingHours,
      'max_booking_days': maxBookingDays,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });

    for (final groupId in visibleGroupIds) {
      final visibilityRef = _firestore
          .collection(FirestoreCollections.itemVisibilityGroups)
          .doc(
            FirestoreIds.itemVisibilityGroup(
              itemId: itemRef.id,
              groupId: groupId,
            ),
          );

      batch.set(visibilityRef, {
        'id': visibilityRef.id,
        'item_id': itemRef.id,
        'owner_user_id': ownerUserId,
        'group_id': groupId,
        'created_at': now,
        'deleted_at': null,
      });
    }

    if (visibilityMode == 'public_preview') {
      batch.set(
        _firestore
            .collection(FirestoreCollections.itemPublicInfo)
            .doc(itemRef.id),
        {
          'id': itemRef.id,
          'item_id': itemRef.id,
          'owner_user_id': ownerUserId,
          'public_title': title,
          'public_description': description,
          'public_category': category,
          'public_city': null,
          'public_region': null,
          'public_image_url': coverImageUrl,
          'is_publicly_indexable': true,
          'updated_at': now,
        },
      );
    }

    await batch.commit();
    return itemRef.id;
  }

  Future<void> updateItem({
    required String itemId,
    required String ownerUserId,
    required String title,
    required String category,
    required String status,
    String? description,
    String? subcategory,
    int? googleProductCategoryId,
    String? googleProductCategoryPath,
    String? brand,
    String? model,
    String? sizeLabel,
    String condition = 'good',
    String? addressId,
    String? locationText,
    num? latitude,
    num? longitude,
    String? publicLocationText,
    List<String> visibleGroupIds = const [],
  }) async {
    final itemRef = _firestore
        .collection(FirestoreCollections.items)
        .doc(itemId);
    final existingVisibility = await _firestore
        .collection(FirestoreCollections.itemVisibilityGroups)
        .where('item_id', isEqualTo: itemId)
        .get();
    final publicVisible = await _hasPublicGroup(visibleGroupIds);
    final visibleUserIds = await _resolveVisibleUserIds(
      ownerUserId: ownerUserId,
      groupIds: visibleGroupIds,
    );
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();
    final selectedGroupIds = visibleGroupIds.toSet();
    for (final doc in existingVisibility.docs) {
      final groupId = doc.data()['group_id'] as String?;
      if (groupId == null || !selectedGroupIds.contains(groupId)) {
        batch.delete(doc.reference);
      }
    }

    for (final groupId in selectedGroupIds) {
      final visibilityRef = _firestore
          .collection(FirestoreCollections.itemVisibilityGroups)
          .doc(
            FirestoreIds.itemVisibilityGroup(itemId: itemId, groupId: groupId),
          );
      batch.set(visibilityRef, {
        'id': visibilityRef.id,
        'item_id': itemId,
        'owner_user_id': ownerUserId,
        'group_id': groupId,
        'created_at': now,
        'deleted_at': null,
      });
    }

    batch.update(itemRef, {
      'title': title,
      'description': description,
      'category': category,
      'subcategory': subcategory,
      'google_product_category_id': googleProductCategoryId,
      'google_product_category_path': googleProductCategoryPath,
      'brand': brand,
      'model': model,
      'size_label': sizeLabel,
      'condition': condition,
      'address_id': addressId,
      'location_text': locationText,
      'latitude': latitude,
      'longitude': longitude,
      'public_location_text':
          publicLocationText ?? _publicLocationText(locationText),
      'public_latitude': _blurCoordinate(latitude),
      'public_longitude': _blurCoordinate(longitude),
      'status': status,
      'visibility_mode': publicVisible
          ? 'public'
          : visibleGroupIds.isEmpty
          ? 'private'
          : 'groups',
      'visible_group_ids': visibleGroupIds,
      'visible_user_ids': visibleUserIds.toList(),
      'updated_at': now,
    });

    await batch.commit();
  }

  Future<void> updateItemStatus({
    required String itemId,
    required String status,
  }) {
    return _firestore
        .collection(FirestoreCollections.items)
        .doc(itemId)
        .update({
          'status': status,
          'updated_at': FieldValue.serverTimestamp(),
          if (status == 'deleted') 'deleted_at': FieldValue.serverTimestamp(),
          if (status != 'deleted') 'deleted_at': null,
        });
  }

  Future<void> deleteItem(String itemId) {
    return updateItemStatus(itemId: itemId, status: 'deleted');
  }

  Future<String> addItemImage({
    required String itemId,
    required String ownerUserId,
    required String imageUrl,
    String? storagePath,
    bool isCover = false,
    int sortOrder = 0,
  }) async {
    final trimmedUrl = imageUrl.trim();
    if (trimmedUrl.isEmpty) {
      throw ArgumentError.value(imageUrl, 'imageUrl', 'Image URL is required.');
    }

    final imageRef = _firestore
        .collection(FirestoreCollections.itemImages)
        .doc();
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();
    batch.set(imageRef, {
      'id': imageRef.id,
      'item_id': itemId,
      'owner_user_id': ownerUserId,
      'image_url': trimmedUrl,
      'storage_path': storagePath,
      'sort_order': sortOrder,
      'is_cover': isCover,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });
    if (isCover) {
      batch.update(
        _firestore.collection(FirestoreCollections.items).doc(itemId),
        {'cover_image_url': trimmedUrl, 'updated_at': now},
      );
    }
    await batch.commit();
    return imageRef.id;
  }

  Future<void> deleteItemImage(String imageId) {
    return _firestore
        .collection(FirestoreCollections.itemImages)
        .doc(imageId)
        .delete();
  }

  static num? _blurCoordinate(num? coordinate) {
    if (coordinate == null) {
      return null;
    }
    return double.parse(coordinate.toStringAsFixed(3));
  }

  static String? _publicLocationText(String? locationText) {
    final text = locationText?.trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    final parts = text
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts[parts.length - 2]}, ${parts.last}';
    }
    return text;
  }

  Future<String> createUnavailableBlock({
    required String itemId,
    required String ownerUserId,
    required DateTime startTime,
    required DateTime endTime,
    String? reason,
  }) async {
    if (!endTime.isAfter(startTime)) {
      throw ArgumentError.value(endTime, 'endTime', 'Must be after startTime.');
    }

    final blockRef = _firestore
        .collection(FirestoreCollections.itemUnavailableBlocks)
        .doc();
    final now = FieldValue.serverTimestamp();
    await blockRef.set({
      'id': blockRef.id,
      'item_id': itemId,
      'owner_user_id': ownerUserId,
      'start_time': Timestamp.fromDate(startTime),
      'end_time': Timestamp.fromDate(endTime),
      'reason': reason,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });
    return blockRef.id;
  }

  Future<void> deleteUnavailableBlock(String blockId) {
    return _firestore
        .collection(FirestoreCollections.itemUnavailableBlocks)
        .doc(blockId)
        .delete();
  }

  Future<void> refreshVisibilityForOwner(String ownerUserId) async {
    final items = await _firestore
        .collection(FirestoreCollections.items)
        .where('owner_user_id', isEqualTo: ownerUserId)
        .where('status', whereIn: ['active', 'paused'])
        .get();

    final batch = _firestore.batch();
    for (final item in items.docs) {
      final groupIds = await getItemVisibilityGroupIds(item.id);
      final publicVisible = await _hasPublicGroup(groupIds.toList());
      final visibleUserIds = await _resolveVisibleUserIds(
        ownerUserId: ownerUserId,
        groupIds: groupIds.toList(),
      );
      batch.update(item.reference, {
        'visible_user_ids': visibleUserIds.toList(),
        'visibility_mode': publicVisible
            ? 'public'
            : groupIds.isEmpty
            ? 'private'
            : 'groups',
        'visible_group_ids': groupIds.toList(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<bool> _hasPublicGroup(List<String> groupIds) async {
    for (final groupId in groupIds) {
      final group = await _firestore
          .collection(FirestoreCollections.groups)
          .doc(groupId)
          .get();
      if (group.data()?['group_type'] == 'public') {
        return true;
      }
    }
    return false;
  }

  Future<Set<String>> _resolveVisibleUserIds({
    required String ownerUserId,
    required List<String> groupIds,
  }) async {
    final visibleUserIds = <String>{ownerUserId};

    for (final groupId in groupIds) {
      final members = await _firestore
          .collection(FirestoreCollections.groupMembers)
          .where('group_id', isEqualTo: groupId)
          .where('owner_user_id', isEqualTo: ownerUserId)
          .where('status', isEqualTo: 'active')
          .get();

      for (final doc in members.docs) {
        final memberUserId = doc.data()['member_user_id'] as String?;
        if (memberUserId != null) {
          visibleUserIds.add(memberUserId);
        }
      }
    }

    return visibleUserIds;
  }
}
