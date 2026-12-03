import 'package:flutter/material.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class MessengerMark extends StatelessWidget {
  const MessengerMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/Logo.png',
    width: size,
    height: size,
    semanticLabel: context.l10n.appTitle,
  );
}
