import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import '../data/services/notice_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'booking_detail_page.dart';
import 'friends_page.dart';
import 'item_detail_page.dart';

class NoticesPage extends StatefulWidget {
  const NoticesPage({super.key, required this.userId});

  final String userId;

  @override
  State<NoticesPage> createState() => _NoticesPageState();
}

class _NoticesPageState extends State<NoticesPage> {
  final _noticeService = NoticeService();
  final Set<String> _selectedIds = {};

  Future<void> _markRead(bool read) async {
    await _noticeService.markRead(_selectedIds.toList(), read: read);
    setState(_selectedIds.clear);
  }

  Future<void> _deleteSelected() async {
    await _noticeService.softDelete(_selectedIds.toList());
    setState(_selectedIds.clear);
  }

  Future<void> _openNotice(
    QueryDocumentSnapshot<Map<String, dynamic>> notice,
  ) async {
    await _noticeService.markRead([notice.id], read: true);
    if (!mounted) {
      return;
    }
    final rawData = notice.data()['data'];
    final data = rawData is Map
        ? rawData.cast<String, dynamic>()
        : const <String, dynamic>{};
    final bookingId = data['booking_id'] as String?;
    final itemId = data['item_id'] as String?;
    final type = notice.data()['type'] as String?;

    if (type == 'friend_request' || type == 'friend_accepted') {
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => FriendsPage(userId: widget.userId),
        ),
      );
      return;
    }

    if (bookingId != null && bookingId.isNotEmpty) {
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) =>
              BookingDetailPage(bookingId: bookingId, userId: widget.userId),
        ),
      );
      return;
    }
    if (itemId != null && itemId.isNotEmpty) {
      await Navigator.of(context).push(
        CupertinoPageRoute<void>(
          builder: (_) => ItemDetailPage(itemId: itemId, userId: widget.userId),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        leading: const KithubNavBrand(),
        middle: const KithubNavTitle('Notices'),
        trailing: ReportIssueButton(userId: widget.userId, pageName: 'Notices'),
      ),
      child: SafeArea(
        child: WebPageContainer(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _noticeService.watchNotices(widget.userId),
            builder: (context, snapshot) {
              final notices = [...(snapshot.data?.docs ?? const [])]
                ..sort((a, b) {
                  final aTime = a.data()['created_at'];
                  final bTime = b.data()['created_at'];
                  if (aTime is Timestamp && bTime is Timestamp) {
                    return bTime.compareTo(aTime);
                  }
                  return 0;
                });

              return ListView(
                children: [
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text('Manage', style: KithubUi.titleStyle(context)),
                    children: [
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.check_mark_circled),
                        title: const Text('Select all'),
                        onTap: notices.isEmpty
                            ? null
                            : () => setState(() {
                                _selectedIds
                                  ..clear()
                                  ..addAll(notices.map((notice) => notice.id));
                              }),
                      ),
                      if (_selectedIds.isNotEmpty) ...[
                        CupertinoListTile(
                          leading: const Icon(CupertinoIcons.circle),
                          title: Text('Unselect all (${_selectedIds.length})'),
                          onTap: () => setState(_selectedIds.clear),
                        ),
                        CupertinoListTile(
                          leading: const Icon(CupertinoIcons.envelope_open),
                          title: const Text('Mark read'),
                          onTap: () => _markRead(true),
                        ),
                        CupertinoListTile(
                          leading: const Icon(CupertinoIcons.envelope),
                          title: const Text('Mark unread'),
                          onTap: () => _markRead(false),
                        ),
                        CupertinoListTile(
                          leading: const Icon(
                            CupertinoIcons.delete,
                            color: CupertinoColors.systemRed,
                          ),
                          title: const Text('Delete selected'),
                          onTap: _deleteSelected,
                        ),
                      ],
                    ],
                  ),
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'Notices',
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      if (snapshot.hasError)
                        CupertinoListTile(
                          title: const Text('Could not load notices'),
                          subtitle: Text('${snapshot.error}'),
                        ),
                      if (!snapshot.hasData)
                        const CupertinoListTile(
                          title: Text('Loading notices...'),
                        ),
                      if (snapshot.hasData && notices.isEmpty)
                        const CupertinoListTile(
                          leading: Icon(CupertinoIcons.bell),
                          title: Text('No notices yet'),
                          subtitle: Text(
                            'Friend and booking updates appear here.',
                          ),
                        ),
                      for (final notice in notices)
                        _NoticeRow(
                          notice: notice,
                          selected: _selectedIds.contains(notice.id),
                          onToggle: () {
                            setState(() {
                              if (_selectedIds.contains(notice.id)) {
                                _selectedIds.remove(notice.id);
                              } else {
                                _selectedIds.add(notice.id);
                              }
                            });
                          },
                          onOpen: () => _openNotice(notice),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NoticeRow extends StatelessWidget {
  const _NoticeRow({
    required this.notice,
    required this.selected,
    required this.onToggle,
    required this.onOpen,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> notice;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final data = notice.data();
    final unread = data['read_at'] == null;
    return CupertinoListTile(
      leading: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size.square(32),
        onPressed: onToggle,
        child: Icon(
          selected
              ? CupertinoIcons.check_mark_circled_solid
              : unread
              ? CupertinoIcons.bell_fill
              : CupertinoIcons.bell,
          color: selected || unread
              ? CupertinoColors.activeBlue
              : CupertinoColors.systemGrey,
        ),
      ),
      title: Text(data['title'] as String? ?? 'Notice'),
      subtitle: _NoticeSubtitle(data: data),
      additionalInfo: Text(unread ? 'Unread' : 'Read'),
      trailing: const Icon(CupertinoIcons.chevron_forward),
      onTap: onOpen,
    );
  }
}

class _NoticeSubtitle extends StatelessWidget {
  const _NoticeSubtitle({required this.data});

  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final rawNoticeData = data['data'];
    final noticeData = rawNoticeData is Map
        ? rawNoticeData.cast<String, dynamic>()
        : const <String, dynamic>{};
    final actorUserId = data['actor_user_id'] as String?;
    final itemId = noticeData['item_id'] as String?;
    final bookingId = noticeData['booking_id'] as String?;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: actorUserId == null
          ? null
          : UserService().watchUserProfile(actorUserId),
      builder: (context, actorSnapshot) {
        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: itemId == null ? null : ItemService().watchItem(itemId),
          builder: (context, itemSnapshot) {
            final actor = actorSnapshot.data?.data();
            final item = itemSnapshot.data?.data();
            final lines = <String>[
              data['body'] as String? ?? '',
              if (actor != null)
                'From: ${actor['display_name'] as String? ?? actorUserId} (${actor['email'] as String? ?? actorUserId})',
              if (item != null)
                'Item: ${item['title'] as String? ?? itemId}${_categoryText(item)}',
              if (bookingId != null) 'Booking: $bookingId',
              _createdAtText(data['created_at']),
            ]..removeWhere((line) => line.trim().isEmpty);

            return Text(lines.join('\n'));
          },
        );
      },
    );
  }

  String _categoryText(Map<String, dynamic> item) {
    final category =
        item['google_product_category_path'] as String? ??
        item['category'] as String?;
    if (category == null || category.isEmpty) {
      return '';
    }
    return ' · $category';
  }

  String _createdAtText(Object? value) {
    if (value is Timestamp) {
      return 'Created: ${value.toDate()}';
    }
    return '';
  }
}
