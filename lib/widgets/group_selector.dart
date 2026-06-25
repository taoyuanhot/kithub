import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';

import 'kithub_ui.dart';

class GroupSelector extends StatelessWidget {
  const GroupSelector({
    super.key,
    required this.groups,
    required this.selectedGroupIds,
    required this.onChanged,
  });

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> groups;
  final Set<String> selectedGroupIds;
  final ValueChanged<Set<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return CupertinoListSection.insetGrouped(
        margin: KithubUi.sectionMargin,
        backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
        decoration: KithubUi.sectionDecoration(context),
        header: Text('Visibility', style: KithubUi.titleStyle(context)),
        children: const [
          CupertinoListTile(
            leading: Icon(CupertinoIcons.lock),
            title: Text('Only you'),
            subtitle: Text('Create groups to share items with trusted people.'),
          ),
        ],
      );
    }

    return CupertinoListSection.insetGrouped(
      margin: KithubUi.sectionMargin,
      backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
      decoration: KithubUi.sectionDecoration(context),
      header: Text('Visibility', style: KithubUi.titleStyle(context)),
      footer: const Text(
        'Selected groups can see this item. You are always included.',
      ),
      children: [
        for (final group in groups)
          _GroupSelectorRow(
            group: group,
            isSelected: selectedGroupIds.contains(group.id),
            onTap: () {
              final next = Set<String>.from(selectedGroupIds);
              if (next.contains(group.id)) {
                next.remove(group.id);
              } else {
                next.add(group.id);
              }
              onChanged(next);
            },
          ),
      ],
    );
  }
}

class _GroupSelectorRow extends StatelessWidget {
  const _GroupSelectorRow({
    required this.group,
    required this.isSelected,
    required this.onTap,
  });

  final QueryDocumentSnapshot<Map<String, dynamic>> group;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final data = group.data();
    final name = data['name'] as String? ?? 'Group';
    final type = data['group_type'] as String? ?? 'custom';

    return CupertinoListTile(
      leading: Icon(
        isSelected
            ? CupertinoIcons.check_mark_circled_solid
            : CupertinoIcons.circle,
        color: isSelected
            ? CupertinoColors.activeBlue
            : CupertinoColors.systemGrey,
      ),
      title: Text(name),
      subtitle: Text(type),
      trailing: const Icon(CupertinoIcons.chevron_forward, size: 16),
      onTap: onTap,
    );
  }
}
