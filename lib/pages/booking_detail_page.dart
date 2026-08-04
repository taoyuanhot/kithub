import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/booking_service.dart';
import '../data/services/group_service.dart';
import '../data/services/item_service.dart';
import '../data/services/user_service.dart';
import '../widgets/booking_availability.dart';
import '../widgets/brand.dart';
import '../widgets/date_range_calendar.dart';
import '../widgets/item_cover_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/profile_avatar.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';

class BookingDetailPage extends StatefulWidget {
  const BookingDetailPage({
    super.key,
    required this.bookingId,
    required this.userId,
    this.mode,
  });

  final String bookingId;
  final String userId;
  final String? mode;

  @override
  State<BookingDetailPage> createState() => _BookingDetailPageState();
}

class _BookingDetailPageState extends State<BookingDetailPage> {
  final _bookingService = BookingService();
  bool _isSaving = false;
  String? _message;

  Future<void> _run(Future<void> Function(String bookingId) action) async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await action(widget.bookingId);
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _editDates(Map<String, dynamic> booking) async {
    final currentStart = booking['start_time'];
    final currentEnd = booking['end_time'];
    final itemId = booking['item_id'] as String?;
    if (currentStart is! Timestamp || currentEnd is! Timestamp) {
      return;
    }
    if (itemId == null || itemId.isEmpty) {
      return;
    }

    var start = dateOnly(currentStart.toDate());
    var end = dateOnly(currentEnd.toDate().subtract(const Duration(days: 1)));
    var month = DateTime(start.year, start.month);
    var rightMonth = DateTime(start.year, start.month + 1);
    var isSelectingRangeEnd = false;
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: 720,
              color: CupertinoColors.systemBackground.resolveFrom(context),
              child: SafeArea(
                top: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Cancel'),
                          ),
                          const Expanded(
                            child: Center(child: Text('Adjust dates')),
                          ),
                          CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () async {
                              Navigator.of(context).pop();
                              await _run(
                                (_) => _bookingService.updateBookingTime(
                                  bookingId: widget.bookingId,
                                  startTime: start,
                                  endTime: endExclusiveForDate(end),
                                ),
                              );
                            },
                            child: const Text('Save'),
                          ),
                        ],
                      ),
                    ),
                    _BookingEditCalendar(
                      itemId: itemId,
                      excludeBookingId: widget.bookingId,
                      month: month,
                      rightMonth: rightMonth,
                      start: start,
                      end: end,
                      onPreviousMonth: () => setModalState(
                        () => month = DateTime(month.year, month.month - 1),
                      ),
                      onNextMonth: () => setModalState(
                        () => month = DateTime(month.year, month.month + 1),
                      ),
                      onPreviousRightMonth: () => setModalState(
                        () => rightMonth = DateTime(
                          rightMonth.year,
                          rightMonth.month - 1,
                        ),
                      ),
                      onNextRightMonth: () => setModalState(
                        () => rightMonth = DateTime(
                          rightMonth.year,
                          rightMonth.month + 1,
                        ),
                      ),
                      onSelectDate: (date) {
                        final picked = dateOnly(date);
                        setModalState(() {
                          if (!isSelectingRangeEnd ||
                              picked.isBefore(start) ||
                              picked.isAtSameMomentAs(start)) {
                            start = picked;
                            end = picked;
                            isSelectingRangeEnd = true;
                          } else {
                            end = picked;
                            isSelectingRangeEnd = false;
                          }
                        });
                      },
                    ),
                    DateRangeSelectionTile(startDate: start, endDate: end),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: KithubNavTitle(_titleForMode(widget.mode)),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Booking Detail',
          contextData: {'booking_id': widget.bookingId},
        ),
      ),
      child: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _bookingService.watchBooking(widget.bookingId),
          builder: (context, snapshot) {
            final booking = snapshot.data?.data();
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            if (!snapshot.hasData || booking == null) {
              return const Center(child: CupertinoActivityIndicator());
            }

            final status = booking['status'] as String? ?? 'pending';
            final currentUserId = _currentAuthUserId() ?? widget.userId;
            final isOwner = booking['owner_user_id'] == currentUserId;
            final isBorrower = booking['borrower_user_id'] == currentUserId;
            final canChangeDates =
                (isOwner || isBorrower) && status == 'pending';
            final detailMode = isOwner
                ? 'lending'
                : isBorrower
                ? 'borrowing'
                : widget.mode;

            return WebPageContainer(
              child: ListView(
                children: [
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      _titleForMode(detailMode),
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.calendar),
                        title: Text(status),
                        subtitle: Text(_formatRange(booking)),
                      ),
                      _UserInfoTile(
                        label: 'Borrower',
                        userId: booking['borrower_user_id'] as String? ?? '',
                      ),
                      _UserInfoTile(
                        label: 'Owner',
                        userId: booking['owner_user_id'] as String? ?? '',
                      ),
                      CupertinoListTile(
                        title: const Text('Message'),
                        subtitle: Text(
                          booking['request_message'] as String? ?? 'No message',
                        ),
                      ),
                    ],
                  ),
                  _ItemSummary(itemId: booking['item_id'] as String? ?? ''),
                  _BorrowerSummary(
                    borrowerUserId:
                        booking['borrower_user_id'] as String? ?? '',
                    ownerUserId: booking['owner_user_id'] as String? ?? '',
                  ),
                  _BookingActionsPanel(
                    isSaving: _isSaving,
                    message: _message,
                    actions: [
                      if (canChangeDates)
                        _BookingAction(
                          label: 'Edit Dates',
                          onPressed: () => _editDates(booking),
                          isPrimary: true,
                        ),
                      if (isOwner && status == 'pending') ...[
                        _BookingAction(
                          label: 'Approve',
                          onPressed: () => _run(_bookingService.approveBooking),
                          isPrimary: true,
                        ),
                        _BookingAction(
                          label: 'Reject',
                          onPressed: () => _run(_bookingService.rejectBooking),
                          isDestructive: true,
                        ),
                      ],
                      if (isOwner && status == 'approved') ...[
                        _BookingAction(
                          label: 'Move Back to Pending',
                          onPressed: () => _run(_bookingService.markPending),
                        ),
                        _BookingAction(
                          label: 'Reject',
                          onPressed: () => _run(_bookingService.rejectBooking),
                          isDestructive: true,
                        ),
                      ],
                      if (isBorrower &&
                          (status == 'pending' || status == 'approved'))
                        _BookingAction(
                          label: 'Cancel',
                          onPressed: () => _run(_bookingService.cancelBooking),
                          isDestructive: true,
                        ),
                      if (isOwner && status == 'approved')
                        _BookingAction(
                          label: 'Mark Picked Up',
                          onPressed: () => _run(_bookingService.markPickedUp),
                          isPrimary: true,
                        ),
                      if (isOwner && status == 'picked_up') ...[
                        _BookingAction(
                          label: 'Move Back to Approved',
                          onPressed: () =>
                              _run(_bookingService.revertToApproved),
                        ),
                        _BookingAction(
                          label: 'Mark Returned',
                          onPressed: () => _run(_bookingService.markReturned),
                          isPrimary: true,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

String _titleForMode(String? mode) {
  return switch (mode) {
    'borrowing' => 'Borrowing Booking',
    'lending' => 'Lending Booking',
    _ => 'Booking',
  };
}

String? _currentAuthUserId() {
  try {
    return FirebaseAuth.instance.currentUser?.uid;
  } catch (_) {
    return null;
  }
}

class _BookingAction {
  const _BookingAction({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;
  final bool isDestructive;
}

class _BookingActionsPanel extends StatelessWidget {
  const _BookingActionsPanel({
    required this.actions,
    required this.isSaving,
    required this.message,
  });

  final List<_BookingAction> actions;
  final bool isSaving;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: KithubUi.sectionMargin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text('Actions', style: KithubUi.titleStyle(context)),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: KithubUi.sectionDecoration(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (actions.isEmpty)
                  Text(
                    'No actions available',
                    style: KithubUi.detailStyle(context),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final action in actions)
                        _BookingActionButton(
                          action: action,
                          isSaving: isSaving,
                        ),
                    ],
                  ),
                if (isSaving) ...[
                  const SizedBox(height: 14),
                  const Center(child: CupertinoActivityIndicator()),
                ],
                if (message != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    message!,
                    style: CupertinoTheme.of(context).textTheme.textStyle
                        .copyWith(color: CupertinoColors.systemRed),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingActionButton extends StatelessWidget {
  const _BookingActionButton({required this.action, required this.isSaving});

  final _BookingAction action;
  final bool isSaving;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 132),
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        color: action.isPrimary
            ? CupertinoColors.activeBlue
            : action.isDestructive
            ? CupertinoColors.systemRed
            : CupertinoColors.systemGrey5.resolveFrom(context),
        onPressed: isSaving ? null : action.onPressed,
        child: Text(
          action.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: action.isPrimary || action.isDestructive
                ? CupertinoColors.white
                : CupertinoColors.label.resolveFrom(context),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _BookingEditCalendar extends StatelessWidget {
  const _BookingEditCalendar({
    required this.itemId,
    required this.excludeBookingId,
    required this.month,
    required this.rightMonth,
    required this.start,
    required this.end,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onPreviousRightMonth,
    required this.onNextRightMonth,
    required this.onSelectDate,
  });

  final String itemId;
  final String excludeBookingId;
  final DateTime month;
  final DateTime rightMonth;
  final DateTime start;
  final DateTime end;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback onPreviousRightMonth;
  final VoidCallback onNextRightMonth;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final itemService = ItemService();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: itemService.watchItemBookings(itemId),
      builder: (context, bookingSnapshot) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: itemService.watchItemUnavailableBlocks(itemId),
          builder: (context, blockSnapshot) {
            final bookings =
                bookingSnapshot.data?.docs ??
                const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
            final blocks =
                blockSnapshot.data?.docs ??
                const <QueryDocumentSnapshot<Map<String, dynamic>>>[];

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: DateRangeCalendar(
                month: month,
                rightMonth: rightMonth,
                startDate: start,
                endDate: end,
                onPreviousMonth: onPreviousMonth,
                onNextMonth: onNextMonth,
                onPreviousRightMonth: onPreviousRightMonth,
                onNextRightMonth: onNextRightMonth,
                onSelectDate: onSelectDate,
                statusForDate: (date) => bookingAvailabilityStatusForDate(
                  date: date,
                  bookings: bookings,
                  blocks: blocks,
                  excludeBookingId: excludeBookingId,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _UserInfoTile extends StatelessWidget {
  const _UserInfoTile({required this.label, required this.userId});

  final String label;
  final String userId;

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) {
      return CupertinoListTile(title: Text(label), subtitle: const Text(''));
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(userId),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['display_name'] as String?;
        final email = profile?['email'] as String?;
        return CupertinoListTile(
          title: Text(label),
          subtitle: Text(
            [
              if (name != null && name.isNotEmpty) name,
              if (email != null && email.isNotEmpty) email,
              userId,
            ].join(' · '),
          ),
        );
      },
    );
  }
}

class _ItemSummary extends StatelessWidget {
  const _ItemSummary({required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    if (itemId.isEmpty) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: ItemService().watchItem(itemId),
      builder: (context, snapshot) {
        final item = snapshot.data?.data();
        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
          decoration: KithubUi.sectionDecoration(context),
          header: Text('Item', style: KithubUi.titleStyle(context)),
          children: [
            CupertinoListTile(
              leading: ItemCoverThumbnail(
                itemId: itemId,
                coverImageUrl: item?['cover_image_url'] as String?,
              ),
              title: Text(item?['title'] as String? ?? itemId),
              subtitle: Text(
                [
                  item?['category'],
                  item?['brand'],
                  item?['model'],
                  item?['public_location_text'],
                ].whereType<String>().where((v) => v.isNotEmpty).join(' · '),
              ),
            ),
            CupertinoListTile(
              title: const Text('Details'),
              subtitle: Text(
                item?['description'] as String? ?? 'No description',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BorrowerSummary extends StatelessWidget {
  const _BorrowerSummary({
    required this.borrowerUserId,
    required this.ownerUserId,
  });

  final String borrowerUserId;
  final String ownerUserId;

  @override
  Widget build(BuildContext context) {
    if (borrowerUserId.isEmpty) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(borrowerUserId),
      builder: (context, profileSnapshot) {
        final profile = profileSnapshot.data?.data();
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: GroupService().watchOwnedMembershipsForMember(
            ownerUserId: ownerUserId,
            memberUserId: borrowerUserId,
          ),
          builder: (context, groupSnapshot) {
            final groupIds =
                groupSnapshot.data?.docs
                    .map((doc) => doc.data()['group_id'] as String?)
                    .whereType<String>()
                    .toList() ??
                [];
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: GroupService().watchOwnedGroups(ownerUserId),
              builder: (context, ownedGroupsSnapshot) {
                final namesById = {
                  for (final group
                      in ownedGroupsSnapshot.data?.docs ?? const [])
                    group.id: group.data()['name'] as String? ?? group.id,
                };
                final groupNames = groupIds
                    .map((id) => namesById[id] ?? id)
                    .toList();
                return CupertinoListSection.insetGrouped(
                  margin: KithubUi.sectionMargin,
                  backgroundColor:
                      CupertinoColors.secondarySystemGroupedBackground,
                  decoration: KithubUi.sectionDecoration(context),
                  header: Text(
                    'Borrower Profile',
                    style: KithubUi.titleStyle(context),
                  ),
                  children: [
                    CupertinoListTile(
                      leading: ProfileAvatar(
                        imageUrl: profile?['avatar_url'] as String?,
                      ),
                      title: Text(
                        profile?['display_name'] as String? ?? borrowerUserId,
                      ),
                      subtitle: Text(
                        profile?['email'] as String? ?? borrowerUserId,
                      ),
                    ),
                    CupertinoListTile(
                      title: const Text('Bio'),
                      subtitle: Text(profile?['bio'] as String? ?? 'No bio'),
                    ),
                    CupertinoListTile(
                      title: const Text('Your Groups'),
                      subtitle: Text(
                        groupNames.isEmpty
                            ? 'Not in any of your groups'
                            : groupNames.join(', '),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

String _formatRange(Map<String, dynamic> data) {
  final start = data['start_time'];
  final end = data['end_time'];
  if (start is Timestamp && end is Timestamp) {
    return '${start.toDate()} -> ${end.toDate()}';
  }
  return 'No time range';
}
