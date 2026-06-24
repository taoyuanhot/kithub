import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import 'item_thumbnail.dart';

class ItemCoverThumbnail extends StatelessWidget {
  const ItemCoverThumbnail({
    super.key,
    required this.itemId,
    required this.coverImageUrl,
    this.size = 48,
  });

  final String itemId;
  final String? coverImageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final coverUrl = coverImageUrl?.trim();
    if (coverUrl != null && coverUrl.isNotEmpty) {
      return ItemThumbnail(imageUrl: coverUrl, size: size);
    }
    if (itemId.isEmpty) {
      return ItemThumbnail(imageUrl: null, size: size);
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ItemService().watchItemImages(itemId),
      builder: (context, snapshot) {
        final imageUrl = _firstImageUrl(snapshot.data?.docs ?? const []);
        return ItemThumbnail(imageUrl: imageUrl, size: size);
      },
    );
  }

  String? _firstImageUrl(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> images,
  ) {
    if (images.isEmpty) {
      return null;
    }
    final sorted = [...images]
      ..sort((a, b) {
        final aCover = a.data()['is_cover'] == true;
        final bCover = b.data()['is_cover'] == true;
        if (aCover != bCover) {
          return aCover ? -1 : 1;
        }
        final aOrder = a.data()['sort_order'] as int? ?? 0;
        final bOrder = b.data()['sort_order'] as int? ?? 0;
        return aOrder.compareTo(bOrder);
      });
    return sorted.first.data()['image_url'] as String?;
  }
}
