import 'package:flutter/cupertino.dart';

class KithubUi {
  static const double radius = 10;
  static const double pagePadding = 20;
  static const double sectionGap = 20;

  static const EdgeInsets pageInsets = EdgeInsets.all(pagePadding);
  static const EdgeInsets sectionMargin = EdgeInsets.fromLTRB(0, 10, 0, 20);
  static const EdgeInsets compactSectionMargin = EdgeInsets.fromLTRB(
    0,
    8,
    0,
    16,
  );

  static TextStyle titleStyle(BuildContext context) => CupertinoTheme.of(
    context,
  ).textTheme.textStyle.copyWith(fontSize: 20, fontWeight: FontWeight.w700);

  static TextStyle bodyStyle(BuildContext context) => CupertinoTheme.of(
    context,
  ).textTheme.textStyle.copyWith(fontSize: 16, fontWeight: FontWeight.w400);

  static TextStyle detailStyle(BuildContext context) =>
      bodyStyle(context).copyWith(
        fontSize: 13,
        color: CupertinoColors.secondaryLabel.resolveFrom(context),
      );

  static BoxDecoration sectionDecoration(BuildContext context) => BoxDecoration(
    color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(
      context,
    ),
    borderRadius: BorderRadius.circular(radius),
  );

  static BoxDecoration softPanelDecoration(BuildContext context) =>
      BoxDecoration(
        color: CupertinoColors.systemGrey6.resolveFrom(context),
        borderRadius: BorderRadius.circular(radius),
      );
}
