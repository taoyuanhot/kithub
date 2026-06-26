import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/booking_service.dart';
import '../data/services/item_service.dart';
import '../widgets/booking_availability.dart';
import '../widgets/brand.dart';
import '../widgets/date_range_calendar.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/kithub_text_area.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'booking_detail_page.dart';

class BookingRequestPage extends StatefulWidget {
  const BookingRequestPage({
    super.key,
    required this.itemId,
    required this.userId,
  });

  final String itemId;
  final String userId;

  @override
  State<BookingRequestPage> createState() => _BookingRequestPageState();
}

class _BookingRequestPageState extends State<BookingRequestPage> {
  final _messageController = TextEditingController();
  final _bookingService = BookingService();

  late DateTime _startTime = DateTime.now().add(const Duration(days: 1));
  late DateTime _visibleMonth = DateTime(_startTime.year, _startTime.month);
  late DateTime _rightVisibleMonth = DateTime(
    _startTime.year,
    _startTime.month + 1,
  );
  DateTime? _endDate;
  bool _isSaving = false;
  String? _message;

  DateTime get _endTime => endExclusiveForDate(_endDate ?? _startTime);

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _request(Map<String, dynamic> item) async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      final bookingId = await _bookingService.requestBooking(
        itemId: widget.itemId,
        ownerUserId: item['owner_user_id'] as String,
        borrowerUserId: widget.userId,
        startTime: dateOnly(_startTime),
        endTime: _endTime,
        requestMessage: _messageController.text.trim().isEmpty
            ? null
            : _messageController.text.trim(),
      );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacement(
        CupertinoPageRoute<void>(
          builder: (_) => BookingDetailPage(
            bookingId: bookingId,
            userId: widget.userId,
            mode: 'borrowing',
          ),
        ),
      );
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: const KithubNavTitle('Request'),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Booking Request',
          contextData: {'item_id': widget.itemId},
        ),
      ),
      child: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: ItemService().watchItem(widget.itemId),
          builder: (context, snapshot) {
            final item = snapshot.data?.data();
            if (snapshot.hasError) {
              return Center(child: Text('${snapshot.error}'));
            }
            if (!snapshot.hasData || item == null) {
              return const Center(child: CupertinoActivityIndicator());
            }

            return WebPageContainer(
              child: ListView(
                children: [
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text('Item', style: KithubUi.titleStyle(context)),
                    children: [
                      CupertinoListTile(
                        title: Text(
                          item['title'] as String? ?? 'Untitled item',
                        ),
                        subtitle: Text(item['category'] as String? ?? 'other'),
                      ),
                    ],
                  ),
                  BorrowingTimeSection(
                    itemId: widget.itemId,
                    messageController: _messageController,
                    visibleMonth: _visibleMonth,
                    rightVisibleMonth: _rightVisibleMonth,
                    startDate: _startTime,
                    endDate: _endDate,
                    onPreviousMonth: () => setState(
                      () => _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month - 1,
                      ),
                    ),
                    onNextMonth: () => setState(
                      () => _visibleMonth = DateTime(
                        _visibleMonth.year,
                        _visibleMonth.month + 1,
                      ),
                    ),
                    onPreviousRightMonth: () => setState(
                      () => _rightVisibleMonth = DateTime(
                        _rightVisibleMonth.year,
                        _rightVisibleMonth.month - 1,
                      ),
                    ),
                    onNextRightMonth: () => setState(
                      () => _rightVisibleMonth = DateTime(
                        _rightVisibleMonth.year,
                        _rightVisibleMonth.month + 1,
                      ),
                    ),
                    onSelectDate: _selectDate,
                  ),
                  const SizedBox(height: 16),
                  CupertinoButton.filled(
                    onPressed: _isSaving ? null : () => _request(item),
                    child: _isSaving
                        ? const CupertinoActivityIndicator(
                            color: CupertinoColors.white,
                          )
                        : const Text('Send Request'),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: CupertinoColors.systemRed),
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _selectDate(DateTime date) {
    final picked = dateOnly(date);
    setState(() {
      if (_endDate != null || picked.isBefore(dateOnly(_startTime))) {
        _startTime = picked;
        _endDate = null;
      } else if (picked.isAtSameMomentAs(dateOnly(_startTime))) {
        _startTime = picked;
        _endDate = null;
      } else {
        _endDate = picked;
      }
    });
  }
}

class BorrowingTimeSection extends StatelessWidget {
  const BorrowingTimeSection({
    super.key,
    required this.itemId,
    required this.messageController,
    required this.visibleMonth,
    required this.rightVisibleMonth,
    required this.startDate,
    required this.endDate,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onPreviousRightMonth,
    required this.onNextRightMonth,
    required this.onSelectDate,
  });

  final String itemId;
  final TextEditingController messageController;
  final DateTime visibleMonth;
  final DateTime rightVisibleMonth;
  final DateTime startDate;
  final DateTime? endDate;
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

            return CupertinoFormSection.insetGrouped(
              margin: KithubUi.sectionMargin,
              backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
              decoration: KithubUi.sectionDecoration(context),
              header: Text(
                'Borrowing Time',
                style: KithubUi.titleStyle(context),
              ),
              children: [
                CupertinoListTile(
                  title: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: DateRangeCalendar(
                      month: visibleMonth,
                      rightMonth: rightVisibleMonth,
                      startDate: startDate,
                      endDate: endDate,
                      onPreviousMonth: onPreviousMonth,
                      onNextMonth: onNextMonth,
                      onPreviousRightMonth: onPreviousRightMonth,
                      onNextRightMonth: onNextRightMonth,
                      onSelectDate: onSelectDate,
                      statusForDate: (date) => bookingAvailabilityStatusForDate(
                        date: date,
                        bookings: bookings,
                        blocks: blocks,
                      ),
                    ),
                  ),
                ),
                const _AvailabilityLegend(),
                DateRangeSelectionTile(startDate: startDate, endDate: endDate),
                if (bookingSnapshot.hasError || blockSnapshot.hasError)
                  CupertinoListTile(
                    title: const Text('Could not load availability'),
                    subtitle: Text(
                      '${bookingSnapshot.error ?? blockSnapshot.error}',
                    ),
                  ),
                KithubTextAreaRow(
                  controller: messageController,
                  label: 'Message',
                  placeholder: 'Optional request note',
                  maxLines: 3,
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _AvailabilityLegend extends StatelessWidget {
  const _AvailabilityLegend();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          _LegendDot(color: CupertinoColors.systemGrey3, label: 'Pending'),
          SizedBox(width: 18),
          _LegendDot(color: CupertinoColors.systemGrey, label: 'Unavailable'),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: CupertinoDynamicColor.resolve(color, context),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}
