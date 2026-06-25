import 'package:flutter/cupertino.dart';

import 'kithub_ui.dart';

class DateRangeCalendar extends StatelessWidget {
  const DateRangeCalendar({
    super.key,
    required this.month,
    required this.startDate,
    required this.endDate,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelectDate,
    this.rightMonth,
    this.onPreviousRightMonth,
    this.onNextRightMonth,
    this.statusForDate,
  });

  final DateTime month;
  final DateTime? rightMonth;
  final DateTime? startDate;
  final DateTime? endDate;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final VoidCallback? onPreviousRightMonth;
  final VoidCallback? onNextRightMonth;
  final ValueChanged<DateTime> onSelectDate;
  final String? Function(DateTime date)? statusForDate;

  @override
  Widget build(BuildContext context) {
    final secondMonth = rightMonth ?? DateTime(month.year, month.month + 1);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoMonths = constraints.maxWidth >= 760;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: useTwoMonths ? 960 : 620),
            child: Column(
              children: [
                _SelectionSummary(
                  startDate: startDate,
                  endDate: endDate,
                  useTwoColumns: useTwoMonths,
                ),
                const SizedBox(height: 16),
                if (useTwoMonths)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _MonthView(
                          month: month,
                          startDate: startDate,
                          endDate: endDate,
                          onPreviousMonth: onPreviousMonth,
                          onNextMonth: onNextMonth,
                          onSelectDate: onSelectDate,
                          statusForDate: statusForDate,
                        ),
                      ),
                      const SizedBox(width: 34),
                      Expanded(
                        child: _MonthView(
                          month: secondMonth,
                          startDate: startDate,
                          endDate: endDate,
                          onPreviousMonth:
                              onPreviousRightMonth ?? onPreviousMonth,
                          onNextMonth: onNextRightMonth ?? onNextMonth,
                          onSelectDate: onSelectDate,
                          statusForDate: statusForDate,
                        ),
                      ),
                    ],
                  )
                else
                  _MonthView(
                    month: month,
                    startDate: startDate,
                    endDate: endDate,
                    onPreviousMonth: onPreviousMonth,
                    onNextMonth: onNextMonth,
                    onSelectDate: onSelectDate,
                    statusForDate: statusForDate,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SelectionSummary extends StatelessWidget {
  const _SelectionSummary({
    required this.startDate,
    required this.endDate,
    required this.useTwoColumns,
  });

  final DateTime? startDate;
  final DateTime? endDate;
  final bool useTwoColumns;

  @override
  Widget build(BuildContext context) {
    final textStyle = CupertinoTheme.of(context).textTheme.textStyle;

    if (useTwoColumns) {
      return Row(
        children: [
          Expanded(
            child: _SummaryCard(
              child: _SummaryDate(
                label: 'Start',
                value: startDate == null
                    ? 'Select start'
                    : formatDateOnly(startDate!),
              ),
            ),
          ),
          SizedBox(
            width: 34,
            child: Center(
              child: Text(
                'TO',
                style: textStyle.copyWith(
                  color: CupertinoColors.secondaryLabel.resolveFrom(context),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
          Expanded(
            child: _SummaryCard(
              child: _SummaryDate(
                label: 'End',
                value: endDate == null
                    ? 'Select end'
                    : formatDateOnly(endDate!),
                alignEnd: true,
              ),
            ),
          ),
        ],
      );
    }

    return _SummaryCard(
      child: Row(
        children: [
          Expanded(
            child: _SummaryDate(
              label: 'Start',
              value: startDate == null
                  ? 'Select start'
                  : formatDateOnly(startDate!),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'TO',
              style: textStyle.copyWith(
                color: CupertinoColors.secondaryLabel.resolveFrom(context),
                fontWeight: FontWeight.w700,
                letterSpacing: 0,
              ),
            ),
          ),
          Expanded(
            child: _SummaryDate(
              label: 'End',
              value: endDate == null ? 'Select end' : formatDateOnly(endDate!),
              alignEnd: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: KithubUi.softPanelDecoration(context),
      child: child,
    );
  }
}

class _SummaryDate extends StatelessWidget {
  const _SummaryDate({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final textStyle = CupertinoTheme.of(context).textTheme.textStyle;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textStyle.copyWith(
            color: CupertinoColors.secondaryLabel.resolveFrom(context),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: textStyle.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

class _MonthView extends StatelessWidget {
  const _MonthView({
    required this.month,
    required this.startDate,
    required this.endDate,
    required this.onSelectDate,
    required this.onPreviousMonth,
    required this.onNextMonth,
    this.statusForDate,
  });

  final DateTime month;
  final DateTime? startDate;
  final DateTime? endDate;
  final ValueChanged<DateTime> onSelectDate;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final String? Function(DateTime date)? statusForDate;

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday % 7;
    final cells = <DateTime?>[
      for (var i = 0; i < leadingBlanks; i++) null,
      for (var day = 1; day <= daysInMonth; day++)
        DateTime(month.year, month.month, day),
    ];
    while (cells.length % 7 != 0) {
      cells.add(null);
    }

    return Column(
      children: [
        Row(
          children: [
            SizedBox(
              width: 44,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onPreviousMonth,
                child: const Icon(CupertinoIcons.chevron_left),
              ),
            ),
            Expanded(
              child: Text(
                _monthLabel(month),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  inherit: true,
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(
              width: 44,
              child: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: onNextMonth,
                child: const Icon(CupertinoIcons.chevron_right),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Row(
          children: [
            _WeekdayLabel('S'),
            _WeekdayLabel('M'),
            _WeekdayLabel('T'),
            _WeekdayLabel('W'),
            _WeekdayLabel('T'),
            _WeekdayLabel('F'),
            _WeekdayLabel('S'),
          ],
        ),
        const SizedBox(height: 6),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 10,
            crossAxisSpacing: 0,
            childAspectRatio: 1.42,
          ),
          itemCount: cells.length,
          itemBuilder: (context, index) {
            final date = cells[index];
            if (date == null) {
              return const SizedBox.shrink();
            }
            final isStart = _sameDay(date, startDate);
            final isEnd = _sameDay(date, endDate);
            final inRange = _isInRange(date);
            final status = statusForDate?.call(date);
            return CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => onSelectDate(date),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (inRange)
                    Center(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: CupertinoColors.systemBlue.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(KithubUi.radius),
                        ),
                      ),
                    ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _dayColor(
                        context: context,
                        status: status,
                        selected: isStart || isEnd,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '${date.day}',
                      style: TextStyle(
                        color:
                            isStart ||
                                isEnd ||
                                status == 'approved' ||
                                status == 'picked_up' ||
                                status == 'overdue' ||
                                status == 'unavailable'
                            ? CupertinoColors.white
                            : CupertinoColors.label.resolveFrom(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  bool _isInRange(DateTime date) {
    final start = startDate;
    final end = endDate;
    if (start == null || end == null) {
      return false;
    }
    final day = DateTime(date.year, date.month, date.day);
    return day.isAfter(_dateOnly(start)) && day.isBefore(_dateOnly(end));
  }

  Color _dayColor({
    required BuildContext context,
    required String? status,
    required bool selected,
  }) {
    if (selected) {
      return CupertinoColors.activeBlue;
    }
    return switch (status) {
      'approved' ||
      'picked_up' ||
      'overdue' ||
      'unavailable' => CupertinoColors.systemGrey.resolveFrom(context),
      'pending' => CupertinoColors.systemGrey3.resolveFrom(context),
      _ => CupertinoColors.transparent,
    };
  }
}

class DateRangeSelectionTile extends StatelessWidget {
  const DateRangeSelectionTile({
    super.key,
    required this.startDate,
    required this.endDate,
  });

  final DateTime? startDate;
  final DateTime? endDate;

  @override
  Widget build(BuildContext context) {
    final days = _selectedDayCount(startDate, endDate);
    final textStyle = CupertinoTheme.of(
      context,
    ).textTheme.textStyle.copyWith(fontWeight: FontWeight.w400, fontSize: 16);
    final mutedStyle = textStyle.copyWith(
      color: CupertinoColors.secondaryLabel.resolveFrom(context),
      fontSize: 14,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            days <= 0 ? 'Total: select a date range' : 'Total: $days days',
            style: textStyle,
          ),
          const SizedBox(height: 8),
          Text(
            startDate == null
                ? 'No dates selected'
                : endDate == null
                ? 'Start ${formatDateOnly(startDate!)}'
                : '${formatDateOnly(startDate!)} to ${formatDateOnly(endDate!)}',
            style: mutedStyle,
          ),
        ],
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
          color: CupertinoColors.secondaryLabel,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

DateTime dateOnly(DateTime value) => _dateOnly(value);

DateTime endExclusiveForDate(DateTime value) {
  final date = _dateOnly(value);
  return date.add(const Duration(days: 1));
}

int selectedDayCount(DateTime? start, DateTime? end) {
  return _selectedDayCount(start, end);
}

String formatDateOnly(DateTime value) {
  return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool _sameDay(DateTime a, DateTime? b) {
  return b != null && a.year == b.year && a.month == b.month && a.day == b.day;
}

int _selectedDayCount(DateTime? start, DateTime? end) {
  if (start == null) {
    return 0;
  }
  final finish = end ?? start;
  return _dateOnly(finish).difference(_dateOnly(start)).inDays + 1;
}

String _monthLabel(DateTime value) {
  const names = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return '${names[value.month - 1]} ${value.year}';
}
