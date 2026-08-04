import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import '../widgets/brand.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'create_item_page.dart';
import 'item_detail_page.dart';

class ItemsPage extends StatefulWidget {
  const ItemsPage({super.key, required this.userId});

  final String userId;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  final _searchController = TextEditingController();
  String _statusFilter = 'all';

  @override
  void initState() {
    super.initState();
    ItemService().refreshVisibilityForOwner(widget.userId);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openCreate(BuildContext context) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(
        builder: (_) =>
            CreateItemPage(userId: widget.userId, popOnCreated: true),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    String itemId,
    String title,
  ) async {
    final confirmed = await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: const Text('Delete item?'),
        content: Text('Delete "$title" from your item list?'),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          CupertinoDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ItemService().deleteItem(itemId);
    }
  }

  Future<void> _pauseItem(String itemId) {
    return ItemService().updateItemStatus(itemId: itemId, status: 'paused');
  }

  Future<void> _activateItem(String itemId) {
    return ItemService().updateItemStatus(itemId: itemId, status: 'active');
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
        leading: const KithubNavBrand(),
        middle: const KithubNavTitle('Items'),
        trailing: ReportIssueButton(userId: widget.userId, pageName: 'Items'),
      ),
      child: SafeArea(
        child: Stack(
          children: [
            WebPageContainer(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        CupertinoSearchTextField(
                          controller: _searchController,
                          placeholder: 'Search items',
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 10),
                        CupertinoSlidingSegmentedControl<String>(
                          groupValue: _statusFilter,
                          children: const {
                            'all': Text('All'),
                            'active': Text('Active'),
                            'paused': Text('Paused'),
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
                      stream: ItemService().watchMyItems(widget.userId),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(child: Text('${snapshot.error}'));
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CupertinoActivityIndicator(),
                          );
                        }

                        final query = _searchController.text
                            .trim()
                            .toLowerCase();
                        final filtered =
                            snapshot.data!.docs.where((item) {
                              final data = item.data();
                              final haystack = [
                                data['title'],
                                data['description'],
                                data['category'],
                                data['google_product_category_path'],
                                data['brand'],
                                data['model'],
                              ].whereType<String>().join(' ').toLowerCase();
                              final statusOk =
                                  _statusFilter == 'all' ||
                                  data['status'] == _statusFilter;
                              final queryOk =
                                  query.isEmpty || haystack.contains(query);
                              return statusOk && queryOk;
                            }).toList()..sort((a, b) {
                              final aTime = a.data()['updated_at'];
                              final bTime = b.data()['updated_at'];
                              if (aTime is Timestamp && bTime is Timestamp) {
                                return bTime.compareTo(aTime);
                              }
                              return 0;
                            });

                        if (filtered.isEmpty) {
                          return const Center(child: Text('No items found.'));
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.only(bottom: 92),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return _OwnedItemRow(
                              item: item,
                              userId: widget.userId,
                              onPause: () => _pauseItem(item.id),
                              onActivate: () => _activateItem(item.id),
                              onDelete: () => _confirmDelete(
                                context,
                                item.id,
                                item.data()['title'] as String? ?? 'item',
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 24,
              bottom: 24,
              child: CupertinoButton.filled(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                onPressed: () => _openCreate(context),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(CupertinoIcons.plus, size: 18),
                    SizedBox(width: 8),
                    Text('Create Item'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnedItemRow extends StatelessWidget {
  const _OwnedItemRow({
    required this.item,
    required this.userId,
    required this.onPause,
    required this.onActivate,
    required this.onDelete,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> item;
  final String userId;
  final Future<void> Function() onPause;
  final Future<void> Function() onActivate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final data = item.data();
    final title = data['title'] as String? ?? 'Untitled item';
    final status = data['status'] as String? ?? 'active';
    final category =
        data['google_product_category_path'] as String? ??
        data['category'] as String? ??
        'item';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
          context,
        ),
        borderRadius: BorderRadius.circular(KithubUi.radius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ItemThumbnail(imageUrl: data['cover_image_url'] as String?, size: 96),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CupertinoTheme.of(
                    context,
                  ).textTheme.textStyle.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  '$category · $status',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (data['description'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    data['description'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          _ItemActionStack(
            actions: [
              _ItemRowAction(
                label: 'Manage',
                onPressed: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) =>
                          ItemDetailPage(itemId: item.id, userId: userId),
                    ),
                  );
                },
                isPrimary: true,
              ),
              if (status == 'active')
                _ItemRowAction(label: 'Pause', onPressed: onPause)
              else if (status == 'paused') ...[
                _ItemRowAction(
                  label: 'Activate',
                  onPressed: onActivate,
                  isSuccess: true,
                ),
                _ItemRowAction(
                  label: 'Delete',
                  onPressed: onDelete,
                  isDestructive: true,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ItemRowAction {
  const _ItemRowAction({
    required this.label,
    required this.onPressed,
    this.isPrimary = false,
    this.isSuccess = false,
    this.isDestructive = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool isPrimary;
  final bool isSuccess;
  final bool isDestructive;
}

class _ItemActionStack extends StatelessWidget {
  const _ItemActionStack({required this.actions});

  final List<_ItemRowAction> actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < actions.length; index++) ...[
            if (index > 0) const SizedBox(height: 8),
            _ItemActionButton(action: actions[index]),
          ],
        ],
      ),
    );
  }
}

class _ItemActionButton extends StatelessWidget {
  const _ItemActionButton({required this.action});

  final _ItemRowAction action;

  @override
  Widget build(BuildContext context) {
    final background = action.isPrimary
        ? CupertinoColors.activeBlue
        : action.isSuccess
        ? CupertinoColors.activeGreen
        : action.isDestructive
        ? CupertinoColors.systemRed.withValues(alpha: 0.12)
        : CupertinoColors.systemGrey5.resolveFrom(context);
    final foreground = action.isPrimary
        ? CupertinoColors.white
        : action.isSuccess
        ? CupertinoColors.white
        : action.isDestructive
        ? CupertinoColors.systemRed.resolveFrom(context)
        : CupertinoColors.label.resolveFrom(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: action.onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(7),
          border: action.isDestructive
              ? Border.all(
                  color: CupertinoColors.systemRed.withValues(alpha: 0.2),
                )
              : null,
        ),
        child: Text(
          action.label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: foreground,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
