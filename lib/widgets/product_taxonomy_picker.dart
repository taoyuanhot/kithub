import 'package:flutter/cupertino.dart';

import '../data/services/product_taxonomy_service.dart';
import 'kithub_ui.dart';

class ProductTaxonomyPicker extends StatefulWidget {
  const ProductTaxonomyPicker({
    super.key,
    required this.selectedId,
    required this.selectedPath,
    required this.onChanged,
    this.suggestedQuery,
  });

  final int? selectedId;
  final String? selectedPath;
  final void Function(ProductTaxonomyCategory category) onChanged;
  final String? suggestedQuery;

  @override
  State<ProductTaxonomyPicker> createState() => _ProductTaxonomyPickerState();
}

class _ProductTaxonomyPickerState extends State<ProductTaxonomyPicker> {
  final _service = ProductTaxonomyService();
  final _controller = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _useSuggestedQuery();
  }

  @override
  void didUpdateWidget(ProductTaxonomyPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.suggestedQuery != widget.suggestedQuery) {
      _useSuggestedQuery();
    }
  }

  void _useSuggestedQuery() {
    final suggested = widget.suggestedQuery?.trim() ?? '';
    if (suggested.isEmpty || _controller.text.trim().isNotEmpty) {
      return;
    }
    _controller.text = suggested;
    _query = suggested;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoListSection.insetGrouped(
      margin: KithubUi.sectionMargin,
      backgroundColor: CupertinoColors.secondarySystemGroupedBackground,
      decoration: KithubUi.sectionDecoration(context),
      header: Text('Product Category', style: KithubUi.titleStyle(context)),
      footer: const Text('Search and select the closest product category.'),
      children: [
        CupertinoListTile(
          leading: const Icon(CupertinoIcons.tag),
          title: Text(widget.selectedPath ?? 'No category selected'),
          subtitle: Text(
            widget.selectedId == null
                ? 'Search below'
                : 'ID ${widget.selectedId}',
          ),
        ),
        CupertinoTextFormFieldRow(
          controller: _controller,
          prefix: const Text('Search'),
          placeholder: 'tent, camera, drill...',
          onChanged: (value) {
            setState(() => _query = value);
          },
        ),
        FutureBuilder<List<ProductTaxonomyCategory>>(
          future: _service.search(_query),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const CupertinoListTile(
                title: Text('Loading taxonomy...'),
              );
            }
            final categories = snapshot.data!;
            if (categories.isEmpty) {
              return const CupertinoListTile(
                title: Text('No categories found'),
              );
            }
            return Column(
              children: [
                for (final category in categories.take(12))
                  CupertinoListTile(
                    leading: Icon(
                      category.id == widget.selectedId
                          ? CupertinoIcons.check_mark_circled_solid
                          : CupertinoIcons.circle,
                      color: category.id == widget.selectedId
                          ? CupertinoColors.activeBlue
                          : CupertinoColors.systemGrey,
                    ),
                    title: Text(
                      category.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '${category.id} · ${category.path}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => widget.onChanged(category),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
