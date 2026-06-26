import 'package:flutter/cupertino.dart';

import 'kithub_ui.dart';

class KithubTextFieldRow extends StatelessWidget {
  const KithubTextFieldRow({
    super.key,
    required this.controller,
    required this.label,
    this.placeholder,
    this.keyboardType,
    this.onChanged,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? placeholder;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return CupertinoFormRow(
      prefix: SizedBox(
        width: 72,
        child: Text(label, maxLines: 1, overflow: TextOverflow.visible),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Container(
          decoration: KithubUi.softPanelDecoration(context),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: CupertinoTextField(
            controller: controller,
            placeholder: placeholder,
            keyboardType: keyboardType,
            padding: EdgeInsets.zero,
            decoration: null,
            onChanged: onChanged,
            onSubmitted: onFieldSubmitted,
            style: KithubUi.bodyStyle(context),
            placeholderStyle: KithubUi.bodyStyle(context).copyWith(
              color: CupertinoColors.placeholderText.resolveFrom(context),
            ),
          ),
        ),
      ),
    );
  }
}

class KithubTextAreaRow extends StatelessWidget {
  const KithubTextAreaRow({
    super.key,
    required this.controller,
    required this.label,
    required this.placeholder,
    this.minLines = 3,
    this.maxLines = 5,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String placeholder;
  final int minLines;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return CupertinoFormRow(
      prefix: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: SizedBox(
          width: 72,
          child: Text(label, maxLines: 1, overflow: TextOverflow.visible),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Container(
          decoration: KithubUi.softPanelDecoration(context),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: CupertinoTextField(
            controller: controller,
            placeholder: placeholder,
            minLines: minLines,
            maxLines: maxLines,
            padding: EdgeInsets.zero,
            decoration: null,
            onChanged: onChanged,
            style: KithubUi.bodyStyle(context),
            placeholderStyle: KithubUi.bodyStyle(context).copyWith(
              color: CupertinoColors.placeholderText.resolveFrom(context),
            ),
          ),
        ),
      ),
    );
  }
}
