import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/address_service.dart';
import '../data/services/group_service.dart';
import '../data/services/item_service.dart';
import '../widgets/address_selector.dart';
import '../widgets/brand.dart';
import '../widgets/group_selector.dart';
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
  bool _isSaving = false;
  String? _message;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _sizeController.dispose();
    super.dispose();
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
    _didLoadVisibility = true;
    final groupIds = await _itemService.getItemVisibilityGroupIds(
      widget.itemId,
    );
    if (mounted) {
      setState(() => _selectedGroupIds = groupIds);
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
      setState(() => _message = 'Item saved.');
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
    _loadVisibility();
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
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
              _status = item['status'] as String? ?? 'active';
              _selectedAddressId = item['address_id'] as String?;
              _googleProductCategoryId =
                  item['google_product_category_id'] as int?;
              _googleProductCategoryPath =
                  item['google_product_category_path'] as String?;
              _didLoadItem = true;
            }

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: GroupService().watchOwnedGroups(widget.userId),
              builder: (context, groupSnapshot) {
                final groups = groupSnapshot.data?.docs ?? [];
                return WebPageContainer(
                  child: ListView(
                    children: [
                      CupertinoFormSection.insetGrouped(
                        header: const Text('Item'),
                        children: [
                          CupertinoTextFormFieldRow(
                            controller: _titleController,
                            prefix: const Text('Title'),
                          ),
                          CupertinoTextFormFieldRow(
                            controller: _descriptionController,
                            prefix: const Text('Notes'),
                            maxLines: 3,
                          ),
                          CupertinoTextFormFieldRow(
                            controller: _brandController,
                            prefix: const Text('Brand'),
                          ),
                          CupertinoTextFormFieldRow(
                            controller: _modelController,
                            prefix: const Text('Model'),
                          ),
                          CupertinoTextFormFieldRow(
                            controller: _sizeController,
                            prefix: const Text('Size'),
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
                                  setState(() => _condition = value);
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
                                'archived': Text('Archive'),
                              },
                              onValueChanged: (value) {
                                if (value != null) {
                                  setState(() => _status = value);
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
                          });
                        },
                      ),
                      GroupSelector(
                        groups: groups,
                        selectedGroupIds: _selectedGroupIds,
                        onChanged: (value) =>
                            setState(() => _selectedGroupIds = value),
                      ),
                      _UnavailableEditor(
                        itemId: widget.itemId,
                        ownerUserId: widget.userId,
                        itemService: _itemService,
                      ),
                      const SizedBox(height: 16),
                      CupertinoButton.filled(
                        onPressed: _isSaving ? null : _save,
                        child: _isSaving
                            ? const CupertinoActivityIndicator(
                                color: CupertinoColors.white,
                              )
                            : const Text('Save Item'),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 16),
                        Text(_message!, textAlign: TextAlign.center),
                      ],
                    ],
                  ),
                );
              },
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
  DateTime _startTime = DateTime.now().add(const Duration(days: 1));
  int _durationDays = 1;
  bool _usesCustomEndTime = false;
  late DateTime _customEndTime = _startTime.add(const Duration(days: 1));
  bool _isSaving = false;
  String? _message;

  Duration get _duration => Duration(days: _durationDays);
  DateTime get _endTime =>
      _usesCustomEndTime ? _customEndTime : _startTime.add(_duration);

  Future<void> _addBlock() async {
    setState(() {
      _isSaving = true;
      _message = null;
    });
    try {
      await widget.itemService.createUnavailableBlock(
        itemId: widget.itemId,
        ownerUserId: widget.ownerUserId,
        startTime: _startTime,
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

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: widget.itemService.watchItemUnavailableBlocks(widget.itemId),
      builder: (context, snapshot) {
        final blocks = [...(snapshot.data?.docs ?? const [])]
          ..sort((a, b) {
            final aTime = a.data()['start_time'];
            final bTime = b.data()['start_time'];
            if (aTime is Timestamp && bTime is Timestamp) {
              return aTime.compareTo(bTime);
            }
            return 0;
          });

        return CupertinoListSection.insetGrouped(
          header: const Text('Unavailable Blocks'),
          footer: const Text(
            'These ranges prevent borrowers from requesting this item.',
          ),
          children: [
            CupertinoFormRow(
              prefix: const Text('Start'),
              child: SizedBox(
                height: 120,
                child: CupertinoDatePicker(
                  key: const ValueKey('unavailable-start-picker'),
                  initialDateTime: _startTime,
                  minimumDate: DateTime.now(),
                  mode: CupertinoDatePickerMode.dateAndTime,
                  onDateTimeChanged: (value) {
                    setState(() {
                      _startTime = value;
                      if (!_customEndTime.isAfter(_startTime)) {
                        _customEndTime = _startTime.add(_duration);
                      }
                    });
                  },
                ),
              ),
            ),
            CupertinoFormRow(
              prefix: const Text('Duration'),
              child: CupertinoSlidingSegmentedControl<int>(
                groupValue: _usesCustomEndTime ? 0 : _durationDays,
                children: const {
                  1: Text('1 day'),
                  2: Text('2 days'),
                  7: Text('1 week'),
                  0: Text('Custom'),
                },
                onValueChanged: (value) {
                  if (value != null) {
                    setState(() {
                      if (value == 0) {
                        _usesCustomEndTime = true;
                        if (!_customEndTime.isAfter(_startTime)) {
                          _customEndTime = _startTime.add(_duration);
                        }
                      } else {
                        _usesCustomEndTime = false;
                        _durationDays = value;
                        _customEndTime = _startTime.add(Duration(days: value));
                      }
                    });
                  }
                },
              ),
            ),
            if (_usesCustomEndTime)
              CupertinoFormRow(
                prefix: const Text('End'),
                child: SizedBox(
                  height: 120,
                  child: CupertinoDatePicker(
                    key: ValueKey('unavailable-end-picker-$_startTime'),
                    initialDateTime: _customEndTime,
                    minimumDate: _startTime.add(const Duration(minutes: 30)),
                    mode: CupertinoDatePickerMode.dateAndTime,
                    onDateTimeChanged: (value) {
                      setState(() => _customEndTime = value);
                    },
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: CupertinoButton.filled(
                onPressed: _isSaving ? null : _addBlock,
                child: _isSaving
                    ? const CupertinoActivityIndicator(
                        color: CupertinoColors.white,
                      )
                    : Text('Add block until ${_formatDateTime(_endTime)}'),
              ),
            ),
            if (_message != null)
              CupertinoListTile(
                title: Text(_message!),
                leading: Icon(
                  _message!.contains('added')
                      ? CupertinoIcons.check_mark_circled
                      : CupertinoIcons.exclamationmark_triangle,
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

String _formatDateTime(DateTime value) {
  return '${value.year}-${_two(value.month)}-${_two(value.day)} ${_two(value.hour)}:${_two(value.minute)}';
}

String _two(int value) => value.toString().padLeft(2, '0');

String _formatRange(Map<String, dynamic> data) {
  final start = data['start_time'];
  final end = data['end_time'];
  if (start is Timestamp && end is Timestamp) {
    return '${start.toDate()} -> ${end.toDate()}';
  }
  return 'No time range';
}
