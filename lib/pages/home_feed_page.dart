import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/item_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/report_issue_button.dart';
import '../widgets/web_page_container.dart';
import 'item_detail_page.dart';

class HomeFeedPage extends StatefulWidget {
  const HomeFeedPage({super.key, required this.userId});

  final String userId;

  @override
  State<HomeFeedPage> createState() => _HomeFeedPageState();
}

class _HomeFeedPageState extends State<HomeFeedPage> {
  final _searchController = TextEditingController();
  String _sortMode = 'updated';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        leading: const KithubNavBrand(),
        middle: const KithubNavTitle('Market'),
        trailing: ReportIssueButton(userId: widget.userId, pageName: 'Market'),
      ),
      child: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ItemService().watchVisibleItems(widget.userId),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _StateMessage(
                icon: CupertinoIcons.exclamationmark_triangle,
                title: 'Could not load items',
                message: snapshot.error.toString(),
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CupertinoActivityIndicator());
            }

            final query = _searchController.text.trim().toLowerCase();
            final items =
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
                  final queryOk = query.isEmpty || haystack.contains(query);
                  return queryOk && data['owner_user_id'] != widget.userId;
                }).toList()..sort((a, b) {
                  if (_sortMode == 'title') {
                    return (a.data()['title'] as String? ?? '').compareTo(
                      b.data()['title'] as String? ?? '',
                    );
                  }
                  if (_sortMode == 'distance') {
                    final aDistance =
                        (a.data()['distance_hint'] as num?) ?? 999999;
                    final bDistance =
                        (b.data()['distance_hint'] as num?) ?? 999999;
                    return aDistance.compareTo(bDistance);
                  }
                  final aTime = a.data()['updated_at'];
                  final bTime = b.data()['updated_at'];
                  if (aTime is Timestamp && bTime is Timestamp) {
                    return bTime.compareTo(aTime);
                  }
                  return 0;
                });
            return WebPageContainer(
              child: ListView.separated(
                padding: const EdgeInsets.only(bottom: 20),
                itemCount: items.isEmpty ? 2 : items.length + 1,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _FeedControls(
                      searchController: _searchController,
                      sortMode: _sortMode,
                      onChanged: () => setState(() {}),
                      onSortChanged: (value) {
                        setState(() => _sortMode = value);
                      },
                    );
                  }
                  if (items.isEmpty) {
                    return _InlineStateMessage(
                      icon: CupertinoIcons.cube_box,
                      title: query.isEmpty ? 'No gear yet' : 'No matching gear',
                      message: query.isEmpty
                          ? 'Items shared by friends or public groups will appear here.'
                          : 'Change search to see more gear.',
                    );
                  }
                  final item = items[index - 1];
                  return _ItemRow(
                    data: item.data(),
                    onTap: () {
                      Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) => ItemDetailPage(
                            itemId: item.id,
                            userId: widget.userId,
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.data, required this.onTap});

  final Map<String, dynamic> data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = data['title'] as String? ?? 'Untitled item';
    final category =
        data['google_product_category_path'] as String? ??
        data['category'] as String? ??
        'other';
    final condition = data['condition'] as String? ?? 'good';
    final description = data['description'] as String?;

    return CupertinoButton(
      padding: EdgeInsets.zero,
      onPressed: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
            context,
          ),
          borderRadius: BorderRadius.circular(KithubUi.radius),
        ),
        child: Row(
          children: [
            ItemThumbnail(
              imageUrl: data['cover_image_url'] as String?,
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
                    style: CupertinoTheme.of(
                      context,
                    ).textTheme.textStyle.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$category · $condition',
                    style: CupertinoTheme.of(context).textTheme.textStyle
                        .copyWith(color: CupertinoColors.secondaryLabel),
                  ),
                  _OwnerName(ownerUserId: data['owner_user_id'] as String?),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: CupertinoTheme.of(context).textTheme.textStyle,
                    ),
                  ],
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
  }
}

class _OwnerName extends StatelessWidget {
  const _OwnerName({required this.ownerUserId});

  final String? ownerUserId;

  @override
  Widget build(BuildContext context) {
    final id = ownerUserId;
    if (id == null || id.isEmpty) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(id),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['display_name'] as String?;
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            name == null || name.isEmpty ? 'Owner: $id' : 'Owner: $name',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        );
      },
    );
  }
}

class _FeedControls extends StatelessWidget {
  const _FeedControls({
    required this.searchController,
    required this.sortMode,
    required this.onChanged,
    required this.onSortChanged,
  });

  final TextEditingController searchController;
  final String sortMode;
  final VoidCallback onChanged;
  final ValueChanged<String> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CupertinoSearchTextField(
          controller: searchController,
          placeholder: 'Search gear',
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 10),
        CupertinoSlidingSegmentedControl<String>(
          groupValue: sortMode,
          children: const {
            'updated': Text('Recent'),
            'title': Text('Title'),
            'distance': Text('Distance'),
          },
          onValueChanged: (value) {
            if (value != null) {
              onSortChanged(value);
            }
          },
        ),
      ],
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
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
            Icon(icon, size: 44, color: CupertinoColors.systemGrey),
            const SizedBox(height: 12),
            Text(
              title,
              style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
                color: CupertinoColors.secondaryLabel,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InlineStateMessage extends StatelessWidget {
  const _InlineStateMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 44),
      child: Column(
        children: [
          Icon(icon, size: 44, color: CupertinoColors.systemGrey),
          const SizedBox(height: 12),
          Text(
            title,
            style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: CupertinoTheme.of(context).textTheme.textStyle.copyWith(
              color: CupertinoColors.secondaryLabel,
            ),
          ),
        ],
      ),
    );
  }
}
