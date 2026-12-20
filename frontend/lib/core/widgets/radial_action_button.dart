import 'package:flutter/material.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class RadialActionButton extends StatelessWidget {
  const RadialActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.autofocus = false,
    this.destructive = false,
    super.key,
  });

  static const diameter = 52.0;

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool autofocus;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final highContrast = MediaQuery.highContrastOf(context);
    return SizedBox.square(
      dimension: diameter,
      child: Material(
        color: colors.surface,
        shape: CircleBorder(
          side: BorderSide(
            color: highContrast ? colors.outline : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          autofocus: autofocus,
          tooltip: label,
          onPressed: onPressed,
          icon: AppIcon(icon, size: AppIconSize.lg),
          style: IconButton.styleFrom(
            foregroundColor: destructive ? colors.error : colors.onSurface,
          ),
        ),
      ),
    );
  }
}
