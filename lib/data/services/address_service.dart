import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore_collections.dart';

class AddressService {
  AddressService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchUserAddresses(
    String userId,
  ) {
    return _firestore
        .collection(FirestoreCollections.userAddresses)
        .where('user_id', isEqualTo: userId)
        .snapshots();
  }

  Future<String> createAddress({
    required String userId,
    required String label,
    required String addressText,
    num? latitude,
    num? longitude,
    bool isDefault = false,
  }) async {
    final trimmedLabel = label.trim();
    final trimmedAddress = addressText.trim();
    if (trimmedLabel.isEmpty || trimmedAddress.isEmpty) {
      throw ArgumentError('Address label and text are required.');
    }

    final ref = _firestore.collection(FirestoreCollections.userAddresses).doc();
    final now = FieldValue.serverTimestamp();
    final batch = _firestore.batch();

    if (isDefault) {
      await _clearDefault(userId, batch);
    }

    batch.set(ref, {
      'id': ref.id,
      'user_id': userId,
      'label': trimmedLabel,
      'address_text': trimmedAddress,
      'latitude': latitude,
      'longitude': longitude,
      'public_address_text': _publicAddressText(trimmedAddress),
      'public_latitude': _blurCoordinate(latitude),
      'public_longitude': _blurCoordinate(longitude),
      'is_default': isDefault,
      'created_at': now,
      'updated_at': now,
      'deleted_at': null,
    });
    await batch.commit();
    return ref.id;
  }

  Future<void> setDefaultAddress({
    required String userId,
    required String addressId,
  }) async {
    final batch = _firestore.batch();
    await _clearDefault(userId, batch);
    batch.update(
      _firestore.collection(FirestoreCollections.userAddresses).doc(addressId),
      {'is_default': true, 'updated_at': FieldValue.serverTimestamp()},
    );
    await batch.commit();
  }

  Future<void> deleteAddress(String addressId) {
    return _firestore
        .collection(FirestoreCollections.userAddresses)
        .doc(addressId)
        .delete();
  }

  Future<void> _clearDefault(String userId, WriteBatch batch) async {
    final defaults = await _firestore
        .collection(FirestoreCollections.userAddresses)
        .where('user_id', isEqualTo: userId)
        .where('is_default', isEqualTo: true)
        .get();
    for (final doc in defaults.docs) {
      batch.update(doc.reference, {
        'is_default': false,
        'updated_at': FieldValue.serverTimestamp(),
      });
    }
  }

  static num? _blurCoordinate(num? coordinate) {
    if (coordinate == null) {
      return null;
    }
    return double.parse(coordinate.toStringAsFixed(3));
  }

  static String _publicAddressText(String text) {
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
}
