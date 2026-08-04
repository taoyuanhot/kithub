import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/address_service.dart';
import '../data/services/group_service.dart';
import '../data/services/image_upload_service.dart';
import '../data/services/item_service.dart';
import '../widgets/address_selector.dart';
import '../widgets/brand.dart';
import '../widgets/booking_availability.dart';
import '../widgets/date_range_calendar.dart';
import '../widgets/group_selector.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/kithub_text_area.dart';
import '../widgets/product_taxonomy_picker.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'address_book_page.dart';

class EditItemPage extends StatefulWidget {
  const EditItemPage({super.key, required this.itemId, required this.userId});

  final String itemId;
  final String userId;

  @override
  State<EditItemPage> createState() => _EditItemPageState();
}

class _EditItemDraft {
  bool hasLocalEdits = false;
  String title = '';
  String description = '';
  String brand = '';
  String model = '';
  String size = '';
  String category = 'camping';
  String condition = 'good';
  String status = 'active';
  int? googleProductCategoryId;
  String? googleProductCategoryPath;
  String? selectedAddressId;
  String? selectedLocationText;
  num? selectedLatitude;
  num? selectedLongitude;
  Set<String> selectedGroupIds = {};
  bool didLoadVisibility = false;
}

class _EditItemPageState extends State<EditItemPage> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _sizeController = TextEditingController();
  final _addressService = AddressService();
  final _itemService = ItemService();

  String _category = 'camping';
  String _condition = 'good';
  String _status = 'active';
  int? _googleProductCategoryId;
  String? _googleProductCategoryPath;
  String? _selectedAddressId;
  String? _selectedLocationText;
  num? _selectedLatitude;
  num? _selectedLongitude;
  Set<String> _selectedGroupIds = {};
  bool _didLoadItem = false;
  bool _didLoadVisibility = false;
  bool _isLoadingVisibility = false;
  bool _isApplyingDraft = false;
  bool _isLeavingAfterSave = false;
  bool _isSaving = false;
  String? _message;
  final _draft = _EditItemDraft();

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_syncDraft);
    _descriptionController.addListener(_syncDraft);
    _brandController.addListener(_syncDraft);
    _modelController.addListener(_syncDraft);
    _sizeController.addListener(_syncDraft);
  }

  @override
  void dispose() {
    _titleController.removeListener(_syncDraft);
    _descriptionController.removeListener(_syncDraft);
    _brandController.removeListener(_syncDraft);
    _modelController.removeListener(_syncDraft);
    _sizeController.removeListener(_syncDraft);
    _titleController.dispose();
    _descriptionController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _sizeController.dispose();
    super.dispose();
  }

  void _syncDraft() {
    if (_isApplyingDraft) {
      return;
    }
    final wasClean = !_draft.hasLocalEdits;
    _draft
      ..hasLocalEdits = true
      ..title = _titleController.text
      ..description = _descriptionController.text
      ..brand = _brandController.text
      ..model = _modelController.text
      ..size = _sizeController.text
      ..category = _category
      ..condition = _condition
      ..status = _status
      ..googleProductCategoryId = _googleProductCategoryId
      ..googleProductCategoryPath = _googleProductCategoryPath
      ..selectedAddressId = _selectedAddressId
      ..selectedLocationText = _selectedLocationText
      ..selectedLatitude = _selectedLatitude
      ..selectedLongitude = _selectedLongitude
      ..selectedGroupIds = Set<String>.from(_selectedGroupIds)
      ..didLoadVisibility = _didLoadVisibility;
    if (wasClean && mounted) {
      setState(() {});
    }
  }

  void _clearDraft() {
    _draft.hasLocalEdits = false;
  }

  Future<bool> _confirmDiscardChanges() async {
    if (!_draft.hasLocalEdits) {
      return true;
    }
    final discard = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Discard unsaved changes?'),
        content: const Text(
          'You have changes that have not been saved. Leave without saving?',
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Editing'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Future<void> _handleBlockedPop() async {
    if (await _confirmDiscardChanges() && mounted) {
      _clearDraft();
      Navigator.of(context).pop();
    }
  }

  void _openAddresses() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => AddressBookPage(userId: widget.userId),
      ),
    );
  }

  Future<void> _loadVisibility() async {
    if (_didLoadVisibility) {
      return;
    }
    if (_isLoadingVisibility) {
      return;
    }
    _isLoadingVisibility = true;
    try {
      final groupIds = await _itemService.getItemVisibilityGroupIds(
        widget.itemId,
      );
      if (mounted) {
        setState(() {
          _selectedGroupIds = groupIds;
          _didLoadVisibility = true;
          _draft.selectedGroupIds = Set<String>.from(groupIds);
          _draft.didLoadVisibility = true;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = '$error');
      }
    } finally {
      _isLoadingVisibility = false;
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _message = 'Title is required.');
      return;
    }
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await _itemService.updateItem(
        itemId: widget.itemId,
        ownerUserId: widget.userId,
        title: title,
        category: _category,
        status: _status,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        googleProductCategoryId: _googleProductCategoryId,
        googleProductCategoryPath: _googleProductCategoryPath,
        brand: _emptyToNull(_brandController.text),
        model: _emptyToNull(_modelController.text),
        sizeLabel: _emptyToNull(_sizeController.text),
        condition: _condition,
        addressId: _selectedAddressId,
        locationText: _selectedLocationText,
        latitude: _selectedLatitude,
        longitude: _selectedLongitude,
        visibleGroupIds: _selectedGroupIds.toList(),
      );
      _clearDraft();
      if (mounted) {
        setState(() {
          _isLeavingAfterSave = true;
          _isSaving = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      }
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted && !_isLeavingAfterSave) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    _loadVisibility();
    return PopScope(
      canPop: !_draft.hasLocalEdits || _isLeavingAfterSave,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBlockedPop();
        }
      },
      child: CupertinoPageScaffold(
        navigationBar: CupertinoNavigationBar(
          transitionBetweenRoutes: false,
          middle: const KithubNavTitle('Edit Item'),
          trailing: ReportIssueButton(
            userId: widget.userId,
            pageName: 'Edit Item',
            contextData: {'item_id': widget.itemId},
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: _itemService.watchItem(widget.itemId),
            builder: (context, itemSnapshot) {
              final item = itemSnapshot.data?.data();
              if (itemSnapshot.hasError) {
                return Center(child: Text('${itemSnapshot.error}'));
              }
              if (!itemSnapshot.hasData || item == null) {
                return const Center(child: CupertinoActivityIndicator());
              }
              if (!_didLoadItem) {
                _isApplyingDraft = true;
                _titleController.text = item['title'] as String? ?? '';
                _descriptionController.text =
                    item['description'] as String? ?? '';
                _brandController.text = item['brand'] as String? ?? '';
                _modelController.text = item['model'] as String? ?? '';
                _sizeController.text = item['size_label'] as String? ?? '';
                _selectedLocationText = item['location_text'] as String?;
                _selectedLatitude = item['latitude'] as num?;
                _selectedLongitude = item['longitude'] as num?;
                _category = item['category'] as String? ?? 'camping';
                _condition = item['condition'] as String? ?? 'good';
                final itemStatus = item['status'] as String? ?? 'active';
                _status = itemStatus == 'active' ? 'active' : 'paused';
                _selectedAddressId = item['address_id'] as String?;
                _googleProductCategoryId =
                    item['google_product_category_id'] as int?;
                _googleProductCategoryPath =
                    item['google_product_category_path'] as String?;
                _didLoadItem = true;
                _isApplyingDraft = false;
              }

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: GroupService().watchOwnedGroups(widget.userId),
                builder: (context, groupSnapshot) {
                  final groups = groupSnapshot.data?.docs ?? [];
                  return WebPageContainer(
                    child: ListView(
                      children: [
                        CupertinoFormSection.insetGrouped(
                          margin: KithubUi.sectionMargin,
                          backgroundColor: CupertinoColors.transparent,
                          decoration: KithubUi.sectionDecoration(context),
                          header: const Text('Item'),
                          children: [
                            KithubTextFieldRow(
                              controller: _titleController,
                              label: 'Title',
                            ),
                            KithubTextAreaRow(
                              controller: _descriptionController,
                              label: 'Notes',
                              placeholder: 'Optional notes',
                              maxLines: 3,
                            ),
                            KithubTextFieldRow(
                              controller: _brandController,
                              label: 'Brand',
                            ),
                            KithubTextFieldRow(
                              controller: _modelController,
                              label: 'Model',
                            ),
                            KithubTextFieldRow(
                              controller: _sizeController,
                              label: 'Size',
                            ),
                            CupertinoFormRow(
                              prefix: const Text('Condition'),
                              child: CupertinoSlidingSegmentedControl<String>(
                                groupValue: _condition,
                                children: const {
                                  'new': Text('New'),
                                  'good': Text('Good'),
                                  'worn': Text('Worn'),
                                },
                                onValueChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _condition = value;
                                      _syncDraft();
                                    });
                                  }
                                },
                              ),
                            ),
                            CupertinoFormRow(
                              prefix: const Text('Status'),
                              child: CupertinoSlidingSegmentedControl<String>(
                                groupValue: _status,
                                children: const {
                                  'active': Text('Active'),
                                  'paused': Text('Paused'),
                                },
                                onValueChanged: (value) {
                                  if (value != null) {
                                    setState(() {
                                      _status = value;
                                      _syncDraft();
                                    });
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        ProductTaxonomyPicker(
                          selectedId: _googleProductCategoryId,
                          selectedPath: _googleProductCategoryPath,
                          suggestedQuery: _titleController.text,
                          onChanged: (category) {
                            setState(() {
                              _googleProductCategoryId = category.id;
                              _googleProductCategoryPath = category.path;
                              _category = _categoryFromTaxonomy(category.path);
                              _syncDraft();
                            });
                          },
                        ),
                        AddressSelector(
                          userId: widget.userId,
                          addressService: _addressService,
                          selectedAddressId: _selectedAddressId,
                          onManageAddresses: _openAddresses,
                          onSelected: (address) {
                            final data = address.data();
                            setState(() {
                              _selectedAddressId = address.id;
                              _selectedLocationText =
                                  data['address_text'] as String?;
                              _selectedLatitude = data['latitude'] as num?;
                              _selectedLongitude = data['longitude'] as num?;
                              _syncDraft();
                            });
                          },
                        ),
                        _EditableImagesSection(
                          itemId: widget.itemId,
                          ownerUserId: widget.userId,
                          itemService: _itemService,
                        ),
                        GroupSelector(
                          groups: groups,
                          selectedGroupIds: _selectedGroupIds,
                          onChanged: (value) => setState(() {
                            _selectedGroupIds = value;
                            _didLoadVisibility = true;
                            _syncDraft();
                          }),
                        ),
                        _UnavailableEditor(
                          itemId: widget.itemId,
                          ownerUserId: widget.userId,
                          itemService: _itemService,
                        ),
                        const SizedBox(height: 16),
                        if (_message != null) ...[
                          Text(
                            _message!,
                            textAlign: TextAlign.center,
                            style: CupertinoTheme.of(context)
                                .textTheme
                                .textStyle
                                .copyWith(color: CupertinoColors.systemRed),
                          ),
                          const SizedBox(height: 16),
                        ],
                        CupertinoButton.filled(
                          onPressed: _isSaving ? null : _save,
                          child: _isSaving
                              ? const CupertinoActivityIndicator(
                                  color: CupertinoColors.white,
                                )
                              : const Text('Save Item'),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  String? _emptyToNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _categoryFromTaxonomy(String path) {
    final lower = path.toLowerCase();
    if (lower.contains('camera') || lower.contains('photo')) {
      return 'camera';
    }
    if (lower.contains('tool') || lower.contains('hardware')) {
      return 'tools';
    }
    if (lower.contains('sporting goods') ||
        lower.contains('outdoor') ||
        lower.contains('camping')) {
      return 'camping';
    }
    return 'other';
  }
}

class _EditableImagesSection extends StatefulWidget {
  const _EditableImagesSection({
    required this.itemId,
    required this.ownerUserId,
    required this.itemService,
  });

  final String itemId;
  final String ownerUserId;
  final ItemService itemService;

  @override
  State<_EditableImagesSection> createState() => _EditableImagesSectionState();
}

class _EditableImagesSectionState extends State<_EditableImagesSection> {
  final _uploadService = ImageUploadService();

  bool _isUploading = false;
  String? _message;

  Future<void> _uploadImages({required bool hasExistingImages}) async {
    setState(() {
      _isUploading = true;
      _message = null;
    });
    try {
      final images = await _uploadService.pickLocalImages();
      if (images.isEmpty) {
        return;
      }

      final baseSortOrder = DateTime.now().millisecondsSinceEpoch;
      for (var index = 0; index < images.length; index += 1) {
        final uploaded = await _uploadService.uploadItemImage(
          image: images[index],
          ownerUserId: widget.ownerUserId,
          itemId: widget.itemId,
        );
        await widget.itemService.addItemImage(
          itemId: widget.itemId,
          ownerUserId: widget.ownerUserId,
          imageUrl: uploaded.url,
          storagePath: uploaded.storagePath,
          isCover: !hasExistingImages && index == 0,
          sortOrder: baseSortOrder + index,
        );
      }

      setState(() => _message = '${images.length} image(s) uploaded.');
    } catch (error) {
      setState(() => _message = '$error');
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: widget.itemService.watchItemImages(widget.itemId),
      builder: (context, snapshot) {
        final images =
            <QueryDocumentSnapshot<Map<String, dynamic>>>[
              ...(snapshot.data?.docs ??
                  const <QueryDocumentSnapshot<Map<String, dynamic>>>[]),
            ]..sort((a, b) {
              final aOrder = a.data()['sort_order'];
              final bOrder = b.data()['sort_order'];
              if (aOrder is num && bOrder is num) {
                return aOrder.compareTo(bOrder);
              }
              return 0;
            });

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: Text('Photos', style: KithubUi.titleStyle(context)),
          footer: const Text('You can upload one or more photos at once.'),
          children: [
            CupertinoListTile(
              leading: _isUploading
                  ? const CupertinoActivityIndicator()
                  : const Icon(CupertinoIcons.cloud_upload),
              title: Text(
                _isUploading ? 'Uploading images...' : 'Upload Local Images',
              ),
              subtitle: const Text('Select one or more compressed photos'),
              onTap: _isUploading
                  ? null
                  : () => _uploadImages(hasExistingImages: images.isNotEmpty),
            ),
            if (_message != null)
              CupertinoListTile(
                leading: Icon(
                  _message!.contains('uploaded')
                      ? CupertinoIcons.check_mark_circled
                      : CupertinoIcons.exclamationmark_triangle,
                ),
                title: Text(_message!),
              ),
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load images'),
                subtitle: Text('${snapshot.error}'),
              ),
            if (!snapshot.hasData)
              const CupertinoListTile(title: Text('Loading images...')),
            if (snapshot.hasData && images.isEmpty)
              const CupertinoListTile(title: Text('No photos yet')),
            for (final image in images)
              CupertinoListTile(
                leading: ItemThumbnail(
                  imageUrl: image.data()['image_url'] as String?,
                  size: 44,
                ),
                title: Text(
                  image.data()['is_cover'] == true
                      ? 'Cover image'
                      : 'Item image',
                ),
                subtitle: Text(image.id),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () => widget.itemService.deleteItemImage(image.id),
                  child: const Icon(CupertinoIcons.delete),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _UnavailableEditor extends StatefulWidget {
  const _UnavailableEditor({
    required this.itemId,
    required this.ownerUserId,
    required this.itemService,
  });

  final String itemId;
  final String ownerUserId;
  final ItemService itemService;

  @override
  State<_UnavailableEditor> createState() => _UnavailableEditorState();
}

class _UnavailableEditorState extends State<_UnavailableEditor> {
  late DateTime _startDate = dateOnly(
    DateTime.now().add(const Duration(days: 1)),
  );
  DateTime? _endDate;
  late DateTime _visibleMonth = DateTime(_startDate.year, _startDate.month);
  late DateTime _rightVisibleMonth = DateTime(
    _startDate.year,
    _startDate.month + 1,
  );
  bool _isSaving = false;
  String? _message;

  DateTime get _endTime => endExclusiveForDate(_endDate ?? _startDate);

  Future<void> _addBlock() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await widget.itemService.createUnavailableBlock(
        itemId: widget.itemId,
        ownerUserId: widget.ownerUserId,
        startTime: _startDate,
        endTime: _endTime,
        reason: 'Owner unavailable',
      );
      setState(() => _message = 'Unavailable block added.');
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
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: widget.itemService.watchItemUnavailableBlocks(widget.itemId),
      builder: (context, snapshot) {
        final blocks =
            <QueryDocumentSnapshot<Map<String, dynamic>>>[
              ...(snapshot.data?.docs ??
                  const <QueryDocumentSnapshot<Map<String, dynamic>>>[]),
            ]..sort((a, b) {
              final aTime = a.data()['start_time'];
              final bTime = b.data()['start_time'];
              if (aTime is Timestamp && bTime is Timestamp) {
                return aTime.compareTo(bTime);
              }
              return 0;
            });

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.transparent,
          decoration: KithubUi.sectionDecoration(context),
          header: Text(
            'Unavailable Blocks',
            style: KithubUi.titleStyle(context),
          ),
          footer: const Text(
            'These ranges prevent borrowers from requesting this item.',
          ),
          children: [
            CupertinoListTile(
              title: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: widget.itemService.watchItemBookings(widget.itemId),
                  builder: (context, bookingSnapshot) {
                    final bookings =
                        bookingSnapshot.data?.docs ??
                        const <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                    return DateRangeCalendar(
                      month: _visibleMonth,
                      rightMonth: _rightVisibleMonth,
                      startDate: _startDate,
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
                      statusForDate: (date) => bookingAvailabilityStatusForDate(
                        date: date,
                        bookings: bookings,
                        blocks: blocks,
                      ),
                    );
                  },
                ),
              ),
            ),
            DateRangeSelectionTile(startDate: _startDate, endDate: _endDate),
            if (_message != null)
              CupertinoListTile(
                title: Text(_message!),
                leading: Icon(
                  _message!.contains('added')
                      ? CupertinoIcons.check_mark_circled
                      : CupertinoIcons.exclamationmark_triangle,
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: CupertinoButton.filled(
                onPressed: _isSaving ? null : _addBlock,
                child: _isSaving
                    ? const CupertinoActivityIndicator(
                        color: CupertinoColors.white,
                      )
                    : Text(
                        'Add unavailable block through ${formatDateOnly(_endDate ?? _startDate)}',
                      ),
              ),
            ),
            if (snapshot.hasError)
              CupertinoListTile(
                title: const Text('Could not load unavailable blocks'),
                subtitle: Text('${snapshot.error}'),
              ),
            if (!snapshot.hasData)
              const CupertinoListTile(title: Text('Loading blocks...')),
            if (snapshot.hasData && blocks.isEmpty)
              const CupertinoListTile(title: Text('No unavailable blocks')),
            for (final block in blocks)
              CupertinoListTile(
                title: Text(_formatRange(block.data())),
                subtitle: Text(block.data()['reason'] as String? ?? 'Blocked'),
                trailing: CupertinoButton(
                  padding: EdgeInsets.zero,
                  onPressed: () =>
                      widget.itemService.deleteUnavailableBlock(block.id),
                  child: const Icon(CupertinoIcons.delete),
                ),
              ),
          ],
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
