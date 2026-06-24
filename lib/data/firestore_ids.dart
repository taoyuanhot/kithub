class FirestoreIds {
  const FirestoreIds._();

  static String groupMember({
    required String groupId,
    required String memberUserId,
  }) {
    return '${groupId}_$memberUserId';
  }

  static String itemVisibilityGroup({
    required String itemId,
    required String groupId,
  }) {
    return '${itemId}_$groupId';
  }

  static String bookingReview({
    required String bookingId,
    required String reviewerUserId,
  }) {
    return '${bookingId}_$reviewerUserId';
  }

  static String reviewReply({
    required String reviewId,
    required String userId,
  }) {
    return '${reviewId}_$userId';
  }
}
