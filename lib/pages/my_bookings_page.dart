import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/booking_service.dart';
import '../data/services/item_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/item_cover_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'booking_detail_page.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({
    super.key,
    required this.userId,
    this.initialMode = 'borrowing',
  });

  final String userId;
  final String initialMode;

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> {
  late String _mode = widget.initialMode;
  String _statusFilter = 'all';

  @override
  void didUpdateWidget(MyBookingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialMode != oldWidget.initialMode &&
        widget.initialMode != _mode) {
      _mode = widget.initialMode;
      _statusFilter = 'all';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingService = BookingService();
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        leading: const KithubNavBrand(),
        middle: const KithubNavTitle('Bookings'),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Bookings',
        ),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  children: [
                    CupertinoSlidingSegmentedControl<String>(
                      groupValue: _mode,
                      children: const {
                        'borrowing': Text('Borrowing'),
                        'lending': Text('Lending'),
                      },
                      onValueChanged: (value) {
                        if (value != null) {
                          setState(() => _mode = value);
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    CupertinoSlidingSegmentedControl<String>(
                      groupValue: _statusFilter,
                      children: const {
                        'all': Text('All'),
                        'pending': Text('Pending'),
                        'approved': Text('Approved'),
                        'picked_up': Text('Picked'),
                        'returned': Text('Returned'),
                      },
                      onValueChanged: (value) {
                        if (value != null) {
                          setState(() => _statusFilter = value);
                        }
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _mode == 'borrowing'
                      ? bookingService.watchBorrowing(widget.userId)
                      : bookingService.watchLending(widget.userId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text(snapshot.error.toString()));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CupertinoActivityIndicator());
                    }
                    final bookings = [...snapshot.data!.docs]
                      ..sort((a, b) {
                        final aTime = a.data()['start_time'];
                        final bTime = b.data()['start_time'];
                        if (aTime is Timestamp && bTime is Timestamp) {
                          return bTime.compareTo(aTime);
                        }
                        return 0;
                      });
                    final filtered = _statusFilter == 'all'
                        ? bookings
                        : bookings
                              .where(
                                (booking) =>
                                    booking.data()['status'] == _statusFilter,
                              )
                              .toList();
                    if (filtered.isEmpty) {
                      return Center(child: Text('No $_mode bookings yet.'));
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final booking = filtered[index];
                        return _BookingRow(
                          booking: booking,
                          mode: _mode,
                          onTap: () {
                            Navigator.of(context).push(
                              CupertinoPageRoute<void>(
                                builder: (_) => BookingDetailPage(
                                  bookingId: booking.id,
                                  userId: widget.userId,
                                  mode: _mode,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingRow extends StatelessWidget {
  const _BookingRow({
    required this.booking,
    required this.mode,
    required this.onTap,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> booking;
  final String mode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = booking.data();
    final status = data['status'] as String? ?? 'pending';
    final itemId = data['item_id'] as String? ?? '';
    final borrowerId = data['borrower_user_id'] as String? ?? '';
    final ownerId = data['owner_user_id'] as String? ?? '';
    final otherUserId = mode == 'borrowing' ? ownerId : borrowerId;
    final otherLabel = mode == 'borrowing' ? 'Owner' : 'Borrower';
    final start = data['start_time'];
    final end = data['end_time'];
    final range = start is Timestamp && end is Timestamp
        ? '${start.toDate()} -> ${end.toDate()}'
        : 'No time range';

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ItemService().watchItem(itemId),
      builder: (context, snapshot) {
        final item = snapshot.data?.data();
        final title = item?['title'] as String? ?? itemId;
        final category =
            item?['google_product_category_path'] as String? ??
            item?['category'] as String? ??
            'item';

        return CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CupertinoColors.secondarySystemGroupedBackground
                  .resolveFrom(context),
              borderRadius: BorderRadius.circular(KithubUi.radius),
            ),
            child: Row(
              children: [
                ItemCoverThumbnail(
                  itemId: itemId,
                  coverImageUrl: item?['cover_image_url'] as String?,
                  size: 80,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CupertinoTheme.of(context).textTheme.textStyle
                            .copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text('$status · $category'),
                      const SizedBox(height: 4),
                      _UserNameLine(label: otherLabel, userId: otherUserId),
                      const SizedBox(height: 4),
                      Text(
                        range,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CupertinoTheme.of(context).textTheme.textStyle
                            .copyWith(color: CupertinoColors.secondaryLabel),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  CupertinoIcons.chevron_forward,
                  color: CupertinoColors.systemGrey,
                  size: 18,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _UserNameLine extends StatelessWidget {
  const _UserNameLine({required this.label, required this.userId});

  final String label;
  final String userId;

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(userId),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['display_name'] as String?;
        final email = profile?['email'] as String?;
        final text = name == null || name.isEmpty
            ? '$label: $userId'
            : '$label: $name${email == null || email.isEmpty ? '' : ' · $email'}';
        return Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: CupertinoTheme.of(
            context,
          ).textTheme.textStyle.copyWith(color: CupertinoColors.secondaryLabel),
        );
      },
    );
  }
}
