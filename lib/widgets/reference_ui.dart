import 'package:flutter/material.dart';

import 'brand_ui.dart';

/// Layout primitives shared by the PNG-based screens; the brand theme is unchanged.
class ReferencePanel extends StatelessWidget {
  const ReferencePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Material(
    color: context.andazSurface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(color: context.andazLine),
    ),
    child: Padding(padding: padding, child: child),
  );
}

AppBar referenceAppBar(String title, {List<Widget>? actions}) => AppBar(
  leading: const BackButton(),
  titleSpacing: 4,
  toolbarHeight: 72,
  title: EditorialHeading(title, size: 30),
  actions: actions,
);

class ReferenceLabel extends StatelessWidget {
  const ReferenceLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 9),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}

class ReferenceFooter extends StatelessWidget {
  const ReferenceFooter({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.andazBackground,
      border: Border(top: BorderSide(color: context.andazLine)),
    ),
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
    child: SafeArea(top: false, child: child),
  );
}

void previewMessage(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
