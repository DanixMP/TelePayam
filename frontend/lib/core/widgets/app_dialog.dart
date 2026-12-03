import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class AppDialog extends StatelessWidget {
  const AppDialog({required this.title, this.content, this.actions, super.key});

  final Widget title;
  final Widget? content;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: Colors.transparent,
    elevation: 0,
    insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
    constraints: const BoxConstraints(maxWidth: 520),
    child: SingleChildScrollView(
      child: shadcn.Card(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Semantics(
              header: true,
              namesRoute: true,
              child: DefaultTextStyle.merge(
                style: Theme.of(context).textTheme.titleLarge,
                child: title,
              ),
            ),
            ?content,
            if (actions case final buttons? when buttons.isNotEmpty)
              OverflowBar(
                alignment: MainAxisAlignment.end,
                overflowAlignment: OverflowBarAlignment.end,
                spacing: 8,
                overflowSpacing: 8,
                children: buttons,
              ),
          ],
        ),
      ),
    ),
  );
}
