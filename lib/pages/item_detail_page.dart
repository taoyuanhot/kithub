import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/booking_service.dart';
import '../data/services/group_service.dart';
import '../data/services/image_upload_service.dart';
import '../data/services/item_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/date_range_calendar.dart';
import '../widgets/item_cover_thumbnail.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/kithub_tab_router.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'booking_detail_page.dart';
import 'booking_request_page.dart';
import 'edit_item_page.dart';

class ItemDetailPage extends StatelessWidget {
  const ItemDetailPage({super.key, required this.itemId, required this.userId});

  final String itemId;
  final String userId;

  void _openEdit(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> item,
  ) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => EditItemPage(itemId: item.id, userId: userId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: const KithubNavTitle('Item'),
        trailing: ReportIssueButton(
          userId: userId,
          pageName: 'Item Detail',
          contextData: {'item_id': itemId},
        ),
      ),
      child: SafeArea(
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: ItemService().watchItem(itemId),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _StateMessage(
                title: 'Could not load item',
                message: '${snapshot.error}',
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CupertinoActivityIndicator());
            }
            final item = snapshot.data!;
            final data = item.data();
            if (data == null) {
              return const _StateMessage(
                title: 'Item not found',
                message: 'This item may have been deleted.',
              );
            }

            final isOwner = data['owner_user_id'] == userId;
            final title = data['title'] as String? ?? 'Untitled item';
            final status = data['status'] as String? ?? 'active';

            return WebPageContainer(
              child: ListView(
                children: [
                  _ImageSection(
                    itemId: itemId,
                    ownerUserId: data['owner_user_id'] as String? ?? userId,
                    coverImageUrl: data['cover_image_url'] as String?,
                    isOwner: isOwner,
                  ),
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor:
                        CupertinoColors.secondarySystemGroupedBackground,
                    decoration: KithubUi.sectionDecoration(context),
                    header: Text(
                      'Details',
                      style: KithubUi.titleStyle(context),
                    ),
                    children: [
                      CupertinoListTile(
                        leading: ItemCoverThumbnail(
                          itemId: itemId,
                          coverImageUrl: data['cover_image_url'] as String?,
                          size: 56,
                        ),
                        title: Text(title),
                        subtitle: Text(
                          '${data['category'] ?? 'other'} · $status',
                        ),
                      ),
                      CupertinoListTile(
                        title: const Text('Description'),
                        subtitle: Text(
                          data['description'] as String? ?? 'No description',
                        ),
                      ),
                      CupertinoListTile(
                        title: const Text('Brand / Model'),
                        subtitle: Text(
                          _joinNonEmpty([
                            data['brand'],
                            data['model'],
                            data['size_label'],
                            data['condition'],
                          ]),
                        ),
                      ),
                      CupertinoListTile(
                        title: const Text('Product Category'),
                        subtitle: Text(
                          data['google_product_category_path'] as String? ??
                              'Not selected',
                        ),
                      ),
                      CupertinoListTile(
                        title: const Text('Location'),
                        subtitle: Text(
                          isOwner
                              ? data['location_text'] as String? ??
                                    'No location'
                              : data['public_location_text'] as String? ??
                                    'No public location',
                        ),
                      ),
                      _OwnerInfoTile(
                        ownerUserId: data['owner_user_id'] as String? ?? '',
                      ),
                      _VisibilityTile(
                        ownerUserId: data['owner_user_id'] as String? ?? '',
                        groupIds:
                            (data['visible_group_ids'] as List<dynamic>? ??
                                    const [])
                                .whereType<String>()
                                .toList(),
                        visibleUserIds:
                            (data['visible_user_ids'] as List<dynamic>? ??
                                    const [])
                                .whereType<String>()
                                .toList(),
                        visibilityMode:
                            data['visibility_mode'] as String? ?? 'groups',
                      ),
                    ],
                  ),
                  if (isOwner)
                    CupertinoListSection.insetGrouped(
                      margin: KithubUi.sectionMargin,
                      backgroundColor:
                          CupertinoColors.secondarySystemGroupedBackground,
                      decoration: KithubUi.sectionDecoration(context),
                      header: Text(
                        'Owner Actions',
                        style: KithubUi.titleStyle(context),
                      ),
                      children: [
                        CupertinoListTile(
                          leading: const Icon(CupertinoIcons.pencil),
                          title: const Text('Edit item and visibility'),
                          trailing: const Icon(CupertinoIcons.chevron_forward),
                          onTap: () => _openEdit(context, item),
                        ),
                        CupertinoListTile(
                          leading: const Icon(CupertinoIcons.arrow_clockwise),
                          title: const Text('Refresh visibility'),
                          subtitle: const Text(
                            'Recalculate who can see this item.',
                          ),
                          onTap: () =>
                              ItemService().refreshVisibilityForOwner(userId),
                        ),
                      ],
                    )
                  else if (status == 'active')
                    _InlineBorrowRequest(
                      itemId: itemId,
                      userId: userId,
                      ownerUserId: data['owner_user_id'] as String? ?? '',
                    ),
                  _UnavailableSection(
                    itemId: itemId,
                    ownerUserId: data['owner_user_id'] as String? ?? userId,
                    isOwner: isOwner,
                  ),
                  if (isOwner) _BookingSection(itemId: itemId, userId: userId),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _VisibilityTile extends StatelessWidget {
  const _VisibilityTile({
    required this.ownerUserId,
    required this.groupIds,
    required this.visibleUserIds,
    required this.visibilityMode,
  });

  final String ownerUserId;
  final List<String> groupIds;
  final List<String> visibleUserIds;
  final String visibilityMode;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: GroupService().groupNamesByIds(
        ownerUserId: ownerUserId,
        groupIds: groupIds,
      ),
      builder: (context, snapshot) {
        final groupNames = snapshot.data ?? const <String>[];
        final subtitle = _visibilityText(groupNames);
        return CupertinoListTile(
          title: const Text('Visible to'),
          subtitle: Text(subtitle),
        );
      },
    );
  }

  String _visibilityText(List<String> groupNames) {
    if (visibilityMode == 'public') {
      if (groupNames.isEmpty) {
        return 'Public';
      }
      if (!groupNames.any((name) => name.toLowerCase() == 'public')) {
        return ['Public', ...groupNames].join(', ');
      }
    }
    if (groupNames.isNotEmpty) {
      return groupNames.join(', ');
    }
    if (visibilityMode == 'private' || visibleUserIds.length <= 1) {
      return 'Owner only';
    }
    return '${visibleUserIds.length} people';
  }
}

class _InlineBorrowRequest extends StatefulWidget {
  const _InlineBorrowRequest({
    required this.itemId,
    required this.userId,
    required this.ownerUserId,
  });

  final String itemId;
  final String userId;
  final String ownerUserId;

  @override
  State<_InlineBorrowRequest> createState() => _InlineBorrowRequestState();
}

class _InlineBorrowRequestDraft {
  _InlineBorrowRequestDraft(DateTime defaultStart)
    : startDate = defaultStart,
      visibleMonth = DateTime(defaultStart.year, defaultStart.month),
      rightVisibleMonth = DateTime(defaultStart.year, defaultStart.month + 1);

  String message = '';
  DateTime startDate;
  DateTime? endDate;
  DateTime visibleMonth;
  DateTime rightVisibleMonth;
}

class _InlineBorrowRequestState extends State<_InlineBorrowRequest> {
  static final Map<String, _InlineBorrowRequestDraft> _drafts = {};

  final _messageController = TextEditingController();
  final _bookingService = BookingService();
  late final _InlineBorrowRequestDraft _draft;
  late DateTime _startDate;
  late DateTime _visibleMonth;
  late DateTime _rightVisibleMonth;
  DateTime? _endDate;
  bool _isSaving = false;
  String? _message;

  DateTime get _endTime => endExclusiveForDate(_endDate ?? _startDate);

  @override
  void initState() {
    super.initState();
    final defaultStart = dateOnly(DateTime.now().add(const Duration(days: 1)));
    _draft = _drafts.putIfAbsent(
      '${widget.userId}:${widget.itemId}',
      () => _InlineBorrowRequestDraft(defaultStart),
    );
    _messageController.text = _draft.message;
    _startDate = _draft.startDate;
    _endDate = _draft.endDate;
    _visibleMonth = _draft.visibleMonth;
    _rightVisibleMonth = _draft.rightVisibleMonth;
    _messageController.addListener(_syncDraft);
  }

  @override
  void dispose() {
    _messageController.removeListener(_syncDraft);
    _messageController.dispose();
    super.dispose();
  }

  void _syncDraft() {
    _draft
      ..message = _messageController.text
      ..startDate = _startDate
      ..endDate = _endDate
      ..visibleMonth = _visibleMonth
      ..rightVisibleMonth = _rightVisibleMonth;
  }

  void _clearDraft() {
    _drafts.remove('${widget.userId}:${widget.itemId}');
  }

  Future<void> _send() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await _bookingService.requestBooking(
        itemId: widget.itemId,
        ownerUserId: widget.ownerUserId,
        borrowerUserId: widget.userId,
        startTime: _startDate,
        endTime: _endTime,
        requestMessage: _messageController.text.trim().isEmpty
            ? null
            : _messageController.text.trim(),
      );
      if (!mounted) {
        return;
      }
      _clearDraft();
      Navigator.of(context).popUntil((route) => route.isFirst);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        KithubTabCommands.showBookings(mode: 'borrowing');
      });
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _selectDate(DateTime date) {
    final picked = dateOnly(date);
    setState(() {
      if (_endDate != null || picked.isBefore(_startDate)) {
        _startDate = picked;
        _endDate = null;
      } else if (picked.isAtSameMomentAs(_startDate)) {
        _startDate = picked;
        _endDate = null;
      } else {
        _endDate = picked;
      }
      _syncDraft();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        BorrowingTimeSection(
          itemId: widget.itemId,
          messageController: _messageController,
          visibleMonth: _visibleMonth,
          rightVisibleMonth: _rightVisibleMonth,
          startDate: _startDate,
          endDate: _endDate,
          onPreviousMonth: () => setState(() {
            _visibleMonth = DateTime(
              _visibleMonth.year,
              _visibleMonth.month - 1,
            );
            _syncDraft();
          }),
          onNextMonth: () => setState(() {
            _visibleMonth = DateTime(
              _visibleMonth.year,
              _visibleMonth.month + 1,
            );
            _syncDraft();
          }),
          onPreviousRightMonth: () => setState(() {
            _rightVisibleMonth = DateTime(
              _rightVisibleMonth.year,
              _rightVisibleMonth.month - 1,
            );
            _syncDraft();
          }),
          onNextRightMonth: () => setState(() {
            _rightVisibleMonth = DateTime(
              _rightVisibleMonth.year,
              _rightVisibleMonth.month + 1,
            );
            _syncDraft();
          }),
          onSelectDate: _selectDate,
        ),
        if (_message != null) ...[
          const SizedBox(height: 10),
          Text(
            _message!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: CupertinoColors.systemRed),
          ),
        ],
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CupertinoButton.filled(
            onPressed: _isSaving ? null : _send,
            child: _isSaving
                ? const CupertinoActivityIndicator(color: CupertinoColors.white)
                : const Text('Send Request'),
          ),
        ),
      ],
    );
  }
}

class _OwnerInfoTile extends StatelessWidget {
  const _OwnerInfoTile({required this.ownerUserId});

  final String ownerUserId;

  @override
  Widget build(BuildContext context) {
    if (ownerUserId.isEmpty) {
      return const CupertinoListTile(
        title: Text('Owner'),
        subtitle: Text('Unknown owner'),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(ownerUserId),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['display_name'] as String?;
        final email = profile?['email'] as String?;
        final label = _joinNonEmpty([name, email, ownerUserId]);
        return CupertinoListTile(
          title: const Text('Owner'),
          subtitle: Text(label),
        );
      },
    );
  }
}

class _UnavailableSection extends StatefulWidget {
  const _UnavailableSection({
    required this.itemId,
    required this.ownerUserId,
    required this.isOwner,
  });

  final String itemId;
  final String ownerUserId;
  final bool isOwner;

  @override
  State<_UnavailableSection> createState() => _UnavailableSectionState();
}

class _UnavailableSectionState extends State<_UnavailableSection> {
  final _itemService = ItemService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _itemService.watchItemUnavailableBlocks(widget.itemId),
      builder: (context, snapshot) {
        final now = DateTime.now();
        final blocks = [...(snapshot.data?.docs ?? const [])]
          ..removeWhere((doc) {
            final end = doc.data()['end_time'];
            return end is Timestamp && end.toDate().isBefore(now);
          })
          ..sort((a, b) {
            final aTime = a.data()['start_time'];
            final bTime = b.data()['start_time'];
            if (aTime is Timestamp && bTime is Timestamp) {
              return aTime.compareTo(bTime);
            }
            return 0;
          });

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
          decoration: KithubUi.sectionDecoration(context),
          header: Text(
            'Unavailable Blocks',
            style: KithubUi.titleStyle(context),
          ),
          children: [
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load unavailable blocks'),
                subtitle: Text('${snapshot.error}'),
              ),
            if (!snapshot.hasData)
              const CupertinoListTile(title: Text('Loading blocks...')),
            if (snapshot.hasData && blocks.isEmpty)
              const CupertinoListTile(
                title: Text('No upcoming unavailable blocks'),
              ),
            for (final block in blocks)
              CupertinoListTile(
                title: Text(_formatRange(block.data())),
                subtitle: Text(block.data()['reason'] as String? ?? 'Blocked'),
              ),
          ],
        );
      },
    );
  }
}

class _ImageSection extends StatefulWidget {
  const _ImageSection({
    required this.itemId,
    required this.ownerUserId,
    required this.coverImageUrl,
    required this.isOwner,
  });

  final String itemId;
  final String ownerUserId;
  final String? coverImageUrl;
  final bool isOwner;

  @override
  State<_ImageSection> createState() => _ImageSectionState();
}

class _ImageSectionState extends State<_ImageSection> {
  final _itemService = ItemService();
  final _uploadService = ImageUploadService();
  bool _isSaving = false;

  Future<void> _uploadImage() async {
    setState(() => _isSaving = true);
    try {
      final images = await _uploadService.pickLocalImages();
      if (images.isEmpty) {
        return;
      }
      for (var index = 0; index < images.length; index += 1) {
        final uploaded = await _uploadService.uploadItemImage(
          image: images[index],
          ownerUserId: widget.ownerUserId,
          itemId: widget.itemId,
        );
        await _itemService.addItemImage(
          itemId: widget.itemId,
          ownerUserId: widget.ownerUserId,
          imageUrl: uploaded.url,
          storagePath: uploaded.storagePath,
          isCover: index == 0,
          sortOrder: DateTime.now().millisecondsSinceEpoch + index,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _itemService.watchItemImages(widget.itemId),
      builder: (context, snapshot) {
        final images =
            <QueryDocumentSnapshot<Map<String, dynamic>>>[
              ...(snapshot.data?.docs ??
                  const <QueryDocumentSnapshot<Map<String, dynamic>>>[]),
            ]..sort((a, b) {
              final aOrder = a.data()['sort_order'] as int? ?? 0;
              final bOrder = b.data()['sort_order'] as int? ?? 0;
              return aOrder.compareTo(bOrder);
            });

        final imageUrls = _imageUrls(images, widget.coverImageUrl);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (snapshot.hasError)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text('Could not load photos: ${snapshot.error}'),
              )
            else if (!snapshot.hasData)
              const SizedBox(
                height: 260,
                child: Center(child: CupertinoActivityIndicator()),
              )
            else if (imageUrls.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: _LargePhotoGallery(imageUrls: imageUrls),
              ),
            CupertinoListSection.insetGrouped(
              margin: KithubUi.sectionMargin,
              backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
              decoration: KithubUi.sectionDecoration(context),
              header: Text('Images', style: KithubUi.titleStyle(context)),
              children: [
                if (widget.isOwner)
                  CupertinoListTile(
                    leading: _isSaving
                        ? const CupertinoActivityIndicator()
                        : const Icon(CupertinoIcons.cloud_upload),
                    title: const Text('Upload Local Images'),
                    subtitle: const Text('Stores the file in Firebase Storage'),
                    onTap: _isSaving ? null : _uploadImage,
                  ),
                if (snapshot.hasError)
                  CupertinoListTile(
                    title: const Text('Could not load images'),
                    subtitle: Text('${snapshot.error}'),
                  ),
                if (!snapshot.hasData)
                  const CupertinoListTile(title: Text('Loading images...')),
                if (snapshot.hasData && images.isEmpty)
                  const CupertinoListTile(title: Text('No images')),
                for (final image in images)
                  CupertinoListTile(
                    leading: ItemThumbnail(
                      imageUrl: image.data()['image_url'] as String?,
                      size: 112,
                    ),
                    title: Text(
                      image.data()['is_cover'] == true
                          ? 'Cover image'
                          : 'Image',
                    ),
                    subtitle: Text(image.id),
                    trailing: widget.isOwner
                        ? CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () =>
                                _itemService.deleteItemImage(image.id),
                            child: const Icon(CupertinoIcons.delete),
                          )
                        : null,
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  List<String> _imageUrls(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> images,
    String? coverImageUrl,
  ) {
    final urls = <String>[
      if (coverImageUrl != null && coverImageUrl.trim().isNotEmpty)
        coverImageUrl.trim(),
      ...images
          .map((doc) => doc.data()['image_url'] as String?)
          .whereType<String>()
          .where((url) => url.trim().isNotEmpty)
          .map((url) => url.trim()),
    ];
    return urls.toSet().toList();
  }
}

class _LargePhotoGallery extends StatefulWidget {
  const _LargePhotoGallery({required this.imageUrls});

  final List<String> imageUrls;

  @override
  State<_LargePhotoGallery> createState() => _LargePhotoGalleryState();
}

class _LargePhotoGalleryState extends State<_LargePhotoGallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 360,
          child: Stack(
            children: [
              PageView.builder(
                controller: _controller,
                itemCount: widget.imageUrls.length,
                onPageChanged: (value) => setState(() => _index = value),
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(KithubUi.radius),
                  child: ColoredBox(
                    color: CupertinoColors.systemGrey6.resolveFrom(context),
                    child: Center(
                      child: Image.network(
                        widget.imageUrls[index],
                        fit: BoxFit.contain,
                        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
                        errorBuilder: (_, _, _) => Container(
                          color: CupertinoColors.systemGrey5.resolveFrom(
                            context,
                          ),
                          child: const Icon(CupertinoIcons.photo),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.imageUrls.length > 1) ...[
                Align(
                  alignment: Alignment.centerLeft,
                  child: CupertinoButton(
                    onPressed: _index == 0
                        ? null
                        : () => _controller.previousPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    child: const Icon(CupertinoIcons.chevron_left_circle_fill),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: CupertinoButton(
                    onPressed: _index == widget.imageUrls.length - 1
                        ? null
                        : () => _controller.nextPage(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOut,
                          ),
                    child: const Icon(CupertinoIcons.chevron_right_circle_fill),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (widget.imageUrls.length > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.imageUrls.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: i == _index ? 18 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i == _index
                        ? CupertinoColors.activeBlue
                        : CupertinoColors.systemGrey3,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BookingSection extends StatefulWidget {
  const _BookingSection({required this.itemId, required this.userId});

  final String itemId;
  final String userId;

  @override
  State<_BookingSection> createState() => _BookingSectionState();
}

class _BookingSectionState extends State<_BookingSection> {
  late DateTime _visibleMonth;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _visibleMonth = DateTime(now.year, now.month);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: ItemService().watchItemBookings(widget.itemId),
      builder: (context, snapshot) {
        final allBookings = <QueryDocumentSnapshot<Map<String, dynamic>>>[
          ...(snapshot.data?.docs ??
              const <QueryDocumentSnapshot<Map<String, dynamic>>>[]),
        ];
        final now = DateTime.now();
        final historyCount = allBookings.where((doc) {
          final status = doc.data()['status'];
          final end = doc.data()['end_time'];
          return status == 'returned' ||
              (end is Timestamp && end.toDate().isBefore(now));
        }).length;
        final activeBookings =
            <QueryDocumentSnapshot<Map<String, dynamic>>>[...allBookings]
              ..removeWhere((doc) {
                final status = doc.data()['status'];
                final end = doc.data()['end_time'];
                return ![
                      'pending',
                      'approved',
                      'picked_up',
                      'overdue',
                    ].contains(status) ||
                    (end is Timestamp && end.toDate().isBefore(now));
              })
              ..sort((a, b) {
                final aTime = a.data()['start_time'];
                final bTime = b.data()['start_time'];
                if (aTime is Timestamp && bTime is Timestamp) {
                  return bTime.compareTo(aTime);
                }
                return 0;
              });
        final selectedBookings = _selectedDate == null
            ? const <QueryDocumentSnapshot<Map<String, dynamic>>>[]
            : activeBookings
                  .where(
                    (booking) => _touchesDate(booking.data(), _selectedDate!),
                  )
                  .toList();

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
          decoration: KithubUi.sectionDecoration(context),
          header: Text('Bookings', style: KithubUi.titleStyle(context)),
          children: [
            CupertinoListTile(
              leading: const Icon(CupertinoIcons.clock),
              title: const Text('Historical borrow count'),
              subtitle: Text('$historyCount completed or past bookings'),
            ),
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load bookings'),
                subtitle: Text('${snapshot.error}'),
              ),
            if (!snapshot.hasData)
              const CupertinoListTile(title: Text('Loading bookings...')),
            if (snapshot.hasData)
              CupertinoListTile(
                title: _BookingCalendar(
                  month: _visibleMonth,
                  bookings: activeBookings,
                  selectedDate: _selectedDate,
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
                  onSelectDate: (date) => setState(() => _selectedDate = date),
                ),
              ),
            if (snapshot.hasData && activeBookings.isEmpty)
              const CupertinoListTile(title: Text('No upcoming bookings')),
            for (final booking in selectedBookings)
              CupertinoListTile(
                title: Text(booking.data()['status'] as String? ?? 'booking'),
                subtitle: Text(_formatRange(booking.data())),
                trailing: const Icon(CupertinoIcons.chevron_forward),
                onTap: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) => BookingDetailPage(
                        bookingId: booking.id,
                        userId: widget.userId,
                        mode: booking.data()['owner_user_id'] == widget.userId
                            ? 'lending'
                            : 'borrowing',
                      ),
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  bool _touchesDate(Map<String, dynamic> data, DateTime date) {
    final start = data['start_time'];
    final end = data['end_time'];
    if (start is! Timestamp || end is! Timestamp) {
      return false;
    }
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    return start.toDate().isBefore(dayEnd) && end.toDate().isAfter(dayStart);
  }
}

class _BookingCalendar extends StatelessWidget {
  const _BookingCalendar({
    required this.month,
    required this.bookings,
    required this.selectedDate,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelectDate,
  });

  final DateTime month;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> bookings;
  final DateTime? selectedDate;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelectDate;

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

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          children: [
            Row(
              children: [
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onPreviousMonth,
                  child: const Icon(CupertinoIcons.chevron_left),
                ),
                Expanded(
                  child: Text(
                    '${month.year}-${month.month.toString().padLeft(2, '0')}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: onNextMonth,
                  child: const Icon(CupertinoIcons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                _WeekdayLabel('Sun'),
                _WeekdayLabel('Mon'),
                _WeekdayLabel('Tue'),
                _WeekdayLabel('Wed'),
                _WeekdayLabel('Thu'),
                _WeekdayLabel('Fri'),
                _WeekdayLabel('Sat'),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1.15,
              ),
              itemCount: cells.length,
              itemBuilder: (context, index) {
                final date = cells[index];
                if (date == null) {
                  return const SizedBox.shrink();
                }
                final status = _statusForDate(date);
                final selected =
                    selectedDate != null &&
                    selectedDate!.year == date.year &&
                    selectedDate!.month == date.month &&
                    selectedDate!.day == date.day;
                return _CalendarDayCell(
                  date: date,
                  status: status,
                  selected: selected,
                  onTap: () => onSelectDate(date),
                );
              },
            ),
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LegendDot(
                  color: CupertinoColors.systemGrey3,
                  label: 'Pending',
                ),
                SizedBox(width: 16),
                _LegendDot(
                  color: CupertinoColors.systemGrey,
                  label: 'Approved',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String? _statusForDate(DateTime date) {
    var hasPending = false;
    var hasApproved = false;
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    for (final booking in bookings) {
      final data = booking.data();
      final start = data['start_time'];
      final end = data['end_time'];
      if (start is! Timestamp || end is! Timestamp) {
        continue;
      }
      final touches =
          start.toDate().isBefore(dayEnd) && end.toDate().isAfter(dayStart);
      if (!touches) {
        continue;
      }
      final status = data['status'] as String?;
      if (status == 'pending') {
        hasPending = true;
      }
      if (status == 'approved' ||
          status == 'picked_up' ||
          status == 'overdue') {
        hasApproved = true;
      }
    }
    if (hasApproved) {
      return 'approved';
    }
    if (hasPending) {
      return 'pending';
    }
    return null;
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
          fontSize: 12,
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final DateTime date;
  final String? status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Center(
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _backgroundColor(context),
            borderRadius: BorderRadius.circular(999),
            border: selected
                ? Border.all(color: CupertinoColors.activeBlue, width: 2)
                : null,
          ),
          child: Center(
            child: Text(
              '${date.day}',
              style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                color: status == 'approved'
                    ? CupertinoColors.white
                    : CupertinoColors.label.resolveFrom(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _backgroundColor(BuildContext context) {
    if (status == 'approved') {
      return CupertinoColors.systemGrey.resolveFrom(context);
    }
    if (status == 'pending') {
      return CupertinoColors.systemGrey3.resolveFrom(context);
    }
    return CupertinoColors.systemGrey6.resolveFrom(context);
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
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        const SizedBox(width: 6),
        Text(label),
      ],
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

String _joinNonEmpty(List<Object?> values) {
  final text = values
      .whereType<String>()
      .where((value) => value.trim().isNotEmpty)
      .join(' · ');
  return text.isEmpty ? 'Not specified' : text;
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              CupertinoIcons.exclamationmark_triangle,
              size: 44,
              color: CupertinoColors.systemGrey,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
