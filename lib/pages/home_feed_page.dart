import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import '../data/services/friend_service.dart';
import '../data/services/item_service.dart';
import '../data/services/user_service.dart';
import '../widgets/brand.dart';
import '../widgets/item_thumbnail.dart';
import '../widgets/kithub_ui.dart';
import '../widgets/profile_avatar.dart';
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
  String _browseMode = 'items';
  String? _selectedFriendId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        transitionBetweenRoutes: false,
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

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: ItemService().watchPublicItems(),
              builder: (context, publicSnapshot) {
                if (publicSnapshot.hasError) {
                  return _StateMessage(
                    icon: CupertinoIcons.exclamationmark_triangle,
                    title: 'Could not load public items',
                    message: publicSnapshot.error.toString(),
                  );
                }

                if (!publicSnapshot.hasData) {
                  return const Center(child: CupertinoActivityIndicator());
                }

                return _MarketContent(
                  userId: widget.userId,
                  visibleItems: snapshot.data!.docs,
                  publicItems: publicSnapshot.data!.docs,
                  searchController: _searchController,
                  sortMode: _sortMode,
                  browseMode: _browseMode,
                  selectedFriendId: _selectedFriendId,
                  onChanged: () => setState(() {}),
                  onBrowseModeChanged: (value) {
                    setState(() {
                      _browseMode = value;
                      _selectedFriendId = null;
                      _searchController.clear();
                    });
                  },
                  onSortChanged: (value) {
                    setState(() => _sortMode = value);
                  },
                  onFriendSelected: (friendId) {
                    setState(() {
                      _selectedFriendId = friendId;
                      _searchController.clear();
                    });
                  },
                  onFriendBack: () {
                    setState(() {
                      _selectedFriendId = null;
                      _searchController.clear();
                    });
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _MarketContent extends StatelessWidget {
  const _MarketContent({
    required this.userId,
    required this.visibleItems,
    required this.publicItems,
    required this.searchController,
    required this.sortMode,
    required this.browseMode,
    required this.selectedFriendId,
    required this.onChanged,
    required this.onBrowseModeChanged,
    required this.onSortChanged,
    required this.onFriendSelected,
    required this.onFriendBack,
  });

  final String userId;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> visibleItems;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> publicItems;
  final TextEditingController searchController;
  final String sortMode;
  final String browseMode;
  final String? selectedFriendId;
  final VoidCallback onChanged;
  final ValueChanged<String> onBrowseModeChanged;
  final ValueChanged<String> onSortChanged;
  final ValueChanged<String> onFriendSelected;
  final VoidCallback onFriendBack;

  @override
  Widget build(BuildContext context) {
    final allDocs = <String, QueryDocumentSnapshot<Map<String, dynamic>>>{};
    for (final item in visibleItems) {
      allDocs[item.id] = item;
    }
    for (final item in publicItems) {
      allDocs[item.id] = item;
    }

    final query = searchController.text.trim().toLowerCase();
    final items =
        allDocs.values.where((item) {
          final data = item.data();
          final haystack = [
            data['title'],
            data['description'],
            data['category'],
            data['google_product_category_path'],
            data['brand'],
            data['model'],
          ].whereType<String>().join(' ').toLowerCase();
          final queryOk = browseMode == 'friends' && selectedFriendId == null
              ? true
              : query.isEmpty || haystack.contains(query);
          final ownerId = data['owner_user_id'] as String?;
          final friendOk =
              browseMode != 'friends' ||
              (selectedFriendId != null && ownerId == selectedFriendId);
          return queryOk && friendOk && data['owner_user_id'] != userId;
        }).toList()..sort((a, b) {
          if (sortMode == 'title') {
            return (a.data()['title'] as String? ?? '').compareTo(
              b.data()['title'] as String? ?? '',
            );
          }
          if (sortMode == 'distance') {
            final aDistance = (a.data()['distance_hint'] as num?) ?? 999999;
            final bDistance = (b.data()['distance_hint'] as num?) ?? 999999;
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
      child: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          _FeedControls(
            searchController: searchController,
            sortMode: sortMode,
            browseMode: browseMode,
            selectedFriendId: selectedFriendId,
            onChanged: onChanged,
            onBrowseModeChanged: onBrowseModeChanged,
            onSortChanged: onSortChanged,
          ),
          if (browseMode == 'friends' && selectedFriendId == null) ...[
            const SizedBox(height: 10),
            _FriendListBrowser(
              userId: userId,
              query: query,
              onSelected: onFriendSelected,
            ),
          ] else if (browseMode == 'friends' && selectedFriendId != null) ...[
            const SizedBox(height: 10),
            _SelectedFriendHeader(
              friendId: selectedFriendId!,
              onBack: onFriendBack,
            ),
            const SizedBox(height: 12),
          ] else
            const SizedBox(height: 12),
          if (browseMode == 'friends' && selectedFriendId == null)
            const SizedBox.shrink()
          else if (items.isEmpty)
            _InlineStateMessage(
              icon: CupertinoIcons.cube_box,
              title: query.isEmpty ? 'No gear yet' : 'No matching gear',
              message: query.isEmpty
                  ? 'Items shared by friends or public groups will appear here.'
                  : 'Change search to see more gear.',
            )
          else
            for (final item in items) ...[
              _ItemRow(
                data: item.data(),
                onTap: () {
                  Navigator.of(context).push(
                    CupertinoPageRoute<void>(
                      builder: (_) =>
                          ItemDetailPage(itemId: item.id, userId: userId),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
        ],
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
    final category = _lastCategoryLabel(
      data['google_product_category_path'] as String? ??
          data['category'] as String? ??
          'other',
    );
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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

  String _lastCategoryLabel(String category) {
    final parts = category
        .split('>')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    return parts.isEmpty ? category : parts.last;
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
    required this.browseMode,
    required this.selectedFriendId,
    required this.onChanged,
    required this.onBrowseModeChanged,
    required this.onSortChanged,
  });

  final TextEditingController searchController;
  final String sortMode;
  final String browseMode;
  final String? selectedFriendId;
  final VoidCallback onChanged;
  final ValueChanged<String> onBrowseModeChanged;
  final ValueChanged<String> onSortChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CupertinoSearchTextField(
          controller: searchController,
          placeholder: browseMode == 'friends' && selectedFriendId == null
              ? 'Search friends'
              : 'Search gear',
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 10),
        CupertinoSlidingSegmentedControl<String>(
          groupValue: browseMode,
          children: const {
            'items': Text('All Gear'),
            'friends': Text('By Friend'),
          },
          onValueChanged: (value) {
            if (value != null) {
              onBrowseModeChanged(value);
            }
          },
        ),
        if (browseMode != 'friends' || selectedFriendId != null) ...[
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
      ],
    );
  }
}

class _FriendListBrowser extends StatelessWidget {
  const _FriendListBrowser({
    required this.userId,
    required this.query,
    required this.onSelected,
  });

  final String userId;
  final String query;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FriendService().watchFriendships(userId),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Could not load friends: ${snapshot.error}',
            style: KithubUi.detailStyle(context),
          );
        }
        if (!snapshot.hasData) {
          return const CupertinoActivityIndicator();
        }

        final friendIds = snapshot.data!.docs
            .where((doc) => doc.data()['status'] == 'active')
            .map((doc) {
              final ids = (doc.data()['user_ids'] as List<dynamic>? ?? const [])
                  .whereType<String>()
                  .toList();
              return ids.firstWhere((id) => id != userId, orElse: () => '');
            })
            .where((id) => id.isNotEmpty)
            .toList();

        if (friendIds.isEmpty) {
          return Text('No friends yet', style: KithubUi.detailStyle(context));
        }

        return CupertinoListSection.insetGrouped(
          margin: KithubUi.sectionMargin,
          backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
          decoration: KithubUi.sectionDecoration(context),
          header: const Text('Friends'),
          children: [
            for (final friendId in friendIds)
              _FriendListRow(
                friendId: friendId,
                query: query,
                onPressed: () => onSelected(friendId),
              ),
          ],
        );
      },
    );
  }
}

class _FriendListRow extends StatelessWidget {
  const _FriendListRow({
    required this.friendId,
    required this.query,
    required this.onPressed,
  });

  final String friendId;
  final String query;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(friendId),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['display_name'] as String? ?? friendId;
        final email = profile?['email'] as String? ?? friendId;
        final haystack = '$name $email'.toLowerCase();
        if (query.isNotEmpty && !haystack.contains(query)) {
          return const SizedBox.shrink();
        }
        return CupertinoListTile(
          leading: ProfileAvatar(imageUrl: profile?['avatar_url'] as String?),
          title: Text(name),
          subtitle: Text(email),
          trailing: const Icon(CupertinoIcons.chevron_forward),
          onTap: onPressed,
        );
      },
    );
  }
}

class _SelectedFriendHeader extends StatelessWidget {
  const _SelectedFriendHeader({required this.friendId, required this.onBack});

  final String friendId;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: UserService().watchUserProfile(friendId),
      builder: (context, snapshot) {
        final profile = snapshot.data?.data();
        final name = profile?['display_name'] as String? ?? friendId;
        final email = profile?['email'] as String? ?? friendId;
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: KithubUi.sectionDecoration(context),
          child: Row(
            children: [
              CupertinoButton(
                padding: EdgeInsets.zero,
                minimumSize: const Size(36, 36),
                onPressed: onBack,
                child: const Icon(CupertinoIcons.chevron_left),
              ),
              const SizedBox(width: 8),
              ProfileAvatar(imageUrl: profile?['avatar_url'] as String?),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: KithubUi.titleStyle(context)),
                    Text(email, style: KithubUi.detailStyle(context)),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
