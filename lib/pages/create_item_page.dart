import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/address_service.dart';
import '../data/services/group_service.dart';
import '../data/services/image_upload_service.dart';
import '../data/services/item_service.dart';
import '../widgets/address_selector.dart';
import '../widgets/brand.dart';
import '../widgets/group_selector.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/kithub_text_area.dart';
import '../widgets/product_taxonomy_picker.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'address_book_page.dart';

class CreateItemPage extends StatefulWidget {
  const CreateItemPage({
    super.key,
    required this.userId,
    this.popOnCreated = false,
  });

  final String userId;
  final bool popOnCreated;

  @override
  State<CreateItemPage> createState() => _CreateItemPageState();
}

class _CreateItemDraft {
  String title = '';
  String description = '';
  String brand = '';
  String model = '';
  String size = '';
  String category = 'other';
  String condition = 'good';
  String? selectedAddressId;
  String? selectedLocationText;
  num? selectedLatitude;
  num? selectedLongitude;
  int? googleProductCategoryId;
  String? googleProductCategoryPath;
  List<LocalImage> selectedImages = const [];
  Set<String> selectedGroupIds = {};
  bool didInitializeGroupSelection = false;
}

class _CreateItemPageState extends State<CreateItemPage>
    with AutomaticKeepAliveClientMixin<CreateItemPage> {
  static final Map<String, _CreateItemDraft> _drafts = {};

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _sizeController = TextEditingController();
  final _addressService = AddressService();
  final _uploadService = ImageUploadService();
  final _itemService = ItemService();

  String _category = 'other';
  String _condition = 'good';
  String? _selectedAddressId;
  String? _selectedLocationText;
  num? _selectedLatitude;
  num? _selectedLongitude;
  int? _googleProductCategoryId;
  String? _googleProductCategoryPath;
  List<LocalImage> _selectedImages = const [];
  Set<String> _selectedGroupIds = {};
  bool _didInitializeGroupSelection = false;
  bool _isSaving = false;
  String? _message;
  late final _CreateItemDraft _draft;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _groupsStream;
  final _scrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _draft = _drafts.putIfAbsent(widget.userId, _CreateItemDraft.new);
    _groupsStream = GroupService().watchOwnedGroups(widget.userId);

    _titleController.text = _draft.title;
    _descriptionController.text = _draft.description;
    _brandController.text = _draft.brand;
    _modelController.text = _draft.model;
    _sizeController.text = _draft.size;
    _category = _draft.category;
    _condition = _draft.condition;
    _selectedAddressId = _draft.selectedAddressId;
    _selectedLocationText = _draft.selectedLocationText;
    _selectedLatitude = _draft.selectedLatitude;
    _selectedLongitude = _draft.selectedLongitude;
    _googleProductCategoryId = _draft.googleProductCategoryId;
    _googleProductCategoryPath = _draft.googleProductCategoryPath;
    _selectedImages = _draft.selectedImages;
    _selectedGroupIds = Set<String>.from(_draft.selectedGroupIds);
    _didInitializeGroupSelection = _draft.didInitializeGroupSelection;

    _titleController.addListener(_syncTextDraft);
    _descriptionController.addListener(_syncTextDraft);
    _brandController.addListener(_syncTextDraft);
    _modelController.addListener(_syncTextDraft);
    _sizeController.addListener(_syncTextDraft);
  }

  @override
  void dispose() {
    _titleController.removeListener(_syncTextDraft);
    _descriptionController.removeListener(_syncTextDraft);
    _brandController.removeListener(_syncTextDraft);
    _modelController.removeListener(_syncTextDraft);
    _sizeController.removeListener(_syncTextDraft);
    _scrollController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _sizeController.dispose();
    super.dispose();
  }

  void _syncTextDraft() {
    _draft
      ..title = _titleController.text
      ..description = _descriptionController.text
      ..brand = _brandController.text
      ..model = _modelController.text
      ..size = _sizeController.text;
  }

  void _syncDraftState() {
    _syncTextDraft();
    _draft
      ..category = _category
      ..condition = _condition
      ..selectedAddressId = _selectedAddressId
      ..selectedLocationText = _selectedLocationText
      ..selectedLatitude = _selectedLatitude
      ..selectedLongitude = _selectedLongitude
      ..googleProductCategoryId = _googleProductCategoryId
      ..googleProductCategoryPath = _googleProductCategoryPath
      ..selectedImages = _selectedImages
      ..selectedGroupIds = Set<String>.from(_selectedGroupIds)
      ..didInitializeGroupSelection = _didInitializeGroupSelection;
  }

  void _clearDraft() {
    _drafts.remove(widget.userId);
  }

  void _openAddresses() {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) => AddressBookPage(userId: widget.userId),
      ),
    );
  }

  Future<void> _pickImages() async {
    try {
      final images = await _uploadService.pickLocalImages();
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages = [..._selectedImages, ...images];
          _syncDraftState();
        });
      }
    } catch (error) {
      setState(() => _message = '$error');
    }
  }

  Future<void> _createItem() async {
    final title = _titleController.text.trim();
    final missing = <String>[];
    if (title.isEmpty) {
      missing.add('title');
    }
    if (_googleProductCategoryId == null ||
        (_googleProductCategoryPath ?? '').trim().isEmpty) {
      missing.add('product category');
    }
    if (_selectedAddressId == null) {
      missing.add('saved address');
    }
    if (missing.isNotEmpty) {
      setState(() {
        _message = 'Please complete: ${missing.join(', ')}.';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _message = null;
    });

    try {
      final itemId = await _itemService.createItem(
        ownerUserId: widget.userId,
        title: title,
        category: _category,
        description: _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        googleProductCategoryId: _googleProductCategoryId,
        googleProductCategoryPath: _googleProductCategoryPath,
        addressId: _selectedAddressId,
        brand: _emptyToNull(_brandController.text),
        model: _emptyToNull(_modelController.text),
        sizeLabel: _emptyToNull(_sizeController.text),
        condition: _condition,
        locationText: _selectedLocationText,
        latitude: _selectedLatitude,
        longitude: _selectedLongitude,
        visibleGroupIds: _selectedGroupIds.toList(),
      );

      for (var index = 0; index < _selectedImages.length; index += 1) {
        final uploaded = await _uploadService.uploadItemImage(
          image: _selectedImages[index],
          ownerUserId: widget.userId,
          itemId: itemId,
        );
        await _itemService.addItemImage(
          itemId: itemId,
          ownerUserId: widget.userId,
          imageUrl: uploaded.url,
          storagePath: uploaded.storagePath,
          isCover: index == 0,
          sortOrder: index,
        );
      }

      _titleController.clear();
      _descriptionController.clear();
      _brandController.clear();
      _modelController.clear();
      _sizeController.clear();

      setState(() {
        _selectedAddressId = null;
        _selectedLocationText = null;
        _selectedLatitude = null;
        _selectedLongitude = null;
        _selectedImages = const [];
        _message = 'Item created.';
      });
      _clearDraft();
      if (mounted && (widget.popOnCreated || Navigator.of(context).canPop())) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      setState(() {
        _message = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        middle: const KithubNavTitle('Add'),
        trailing: ReportIssueButton(
          userId: widget.userId,
          pageName: 'Add Item',
        ),
      ),
      child: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _groupsStream,
          builder: (context, snapshot) {
            final groups = snapshot.data?.docs ?? [];
            if (!_didInitializeGroupSelection && groups.isNotEmpty) {
              _selectedGroupIds = groups.map((doc) => doc.id).toSet();
              _didInitializeGroupSelection = true;
              _syncDraftState();
            }

            final groupStatus = snapshot.hasError
                ? 'Could not load groups: ${snapshot.error}'
                : snapshot.connectionState == ConnectionState.waiting
                ? 'Loading groups... You can still create a private item.'
                : groups.isEmpty
                ? 'No groups yet. This item will be visible only to you.'
                : 'Visible to ${_selectedGroupIds.length} selected groups. You are included automatically.';

            return WebPageContainer(
              child: ListView(
                key: PageStorageKey<String>('create-item-${widget.userId}'),
                controller: _scrollController,
                physics: const ClampingScrollPhysics(),
                children: [
                  CupertinoFormSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor: CupertinoColors.transparent,
                    decoration: KithubUi.sectionDecoration(context),
                    header: const Text('Item'),
                    children: [
                      KithubTextFieldRow(
                        controller: _titleController,
                        placeholder: 'Tent, drill, camera...',
                        label: 'Title',
                        onChanged: (_) => setState(() {}),
                      ),
                      KithubTextAreaRow(
                        controller: _descriptionController,
                        label: 'Notes',
                        placeholder: 'Optional notes',
                        maxLines: 3,
                      ),
                      KithubTextFieldRow(
                        controller: _brandController,
                        placeholder: 'Brand',
                        label: 'Brand',
                      ),
                      KithubTextFieldRow(
                        controller: _modelController,
                        placeholder: 'Model',
                        label: 'Model',
                      ),
                      KithubTextFieldRow(
                        controller: _sizeController,
                        placeholder: 'Small, M, 2-person, 18V...',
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
                                _syncDraftState();
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  CupertinoListSection.insetGrouped(
                    margin: KithubUi.sectionMargin,
                    backgroundColor: CupertinoColors.transparent,
                    decoration: KithubUi.sectionDecoration(context),
                    header: const Text('Photo'),
                    children: [
                      CupertinoListTile(
                        leading: _selectedImages.isEmpty
                            ? const Icon(CupertinoIcons.photo)
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  KithubUi.radius,
                                ),
                                child: Image.network(
                                  _selectedImages.first.previewUrl,
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                  webHtmlElementStrategy:
                                      WebHtmlElementStrategy.prefer,
                                ),
                              ),
                        title: Text(
                          _selectedImages.isEmpty
                              ? 'No photo selected'
                              : '${_selectedImages.length} photo(s) selected',
                        ),
                        subtitle: const Text(
                          'Select one or more photos. Images are compressed before upload.',
                        ),
                        trailing: const Icon(CupertinoIcons.plus_circle),
                        onTap: _pickImages,
                      ),
                      for (
                        var index = 0;
                        index < _selectedImages.length;
                        index += 1
                      )
                        CupertinoListTile(
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              KithubUi.radius,
                            ),
                            child: Image.network(
                              _selectedImages[index].previewUrl,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              webHtmlElementStrategy:
                                  WebHtmlElementStrategy.prefer,
                            ),
                          ),
                          title: Text(_selectedImages[index].name),
                          trailing: CupertinoButton(
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              setState(() {
                                final next = [..._selectedImages]
                                  ..removeAt(index);
                                _selectedImages = next;
                                _syncDraftState();
                              });
                            },
                            child: const Icon(CupertinoIcons.delete),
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
                        _syncDraftState();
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
                        _selectedLocationText = data['address_text'] as String?;
                        _selectedLatitude = data['latitude'] as num?;
                        _selectedLongitude = data['longitude'] as num?;
                        _syncDraftState();
                      });
                    },
                  ),
                  GroupSelector(
                    groups: groups,
                    selectedGroupIds: _selectedGroupIds,
                    onChanged: (value) {
                      setState(() {
                        _didInitializeGroupSelection = true;
                        _selectedGroupIds = value;
                        _syncDraftState();
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    groupStatus,
                    textAlign: TextAlign.center,
                    style: CupertinoTheme.of(context).textTheme.textStyle
                        .copyWith(
                          color: snapshot.hasError
                              ? CupertinoColors.systemRed
                              : CupertinoColors.secondaryLabel,
                        ),
                  ),
                  const SizedBox(height: 16),
                  if (_message != null) ...[
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: CupertinoTheme.of(context).textTheme.textStyle
                          .copyWith(
                            color: _message == 'Item created.'
                                ? CupertinoColors.activeGreen
                                : CupertinoColors.systemRed,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  CupertinoButton.filled(
                    onPressed: _isSaving ? null : _createItem,
                    child: _isSaving
                        ? const CupertinoActivityIndicator(
                            color: CupertinoColors.white,
                          )
                        : const Text('Create Item'),
                  ),
                ],
              ),
            );
          },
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
