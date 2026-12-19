import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/widgets/app_icon.dart';

class AppActionRow extends StatelessWidget {
  const AppActionRow({
    required this.title,
    required this.onPressed,
    this.subtitle,
    this.leading,
    this.trailing,
    this.selected,
    this.padding,
    this.showCheck = true,
    super.key,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool? selected;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final style = !showCheck && selected == true
        ? const shadcn.ButtonStyle.secondary()
        : const shadcn.ButtonStyle.ghost();
    return Semantics(
      selected: selected,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: shadcn.Button(
          style: padding == null ? style : style.withPadding(padding: padding),
          onPressed: onPressed,
          alignment: AlignmentDirectional.centerStart,
          disableTransition: MediaQuery.disableAnimationsOf(context),
          child: AppItemRow(
            leading: leading,
            title: title,
            subtitle: subtitle,
            trailing:
                trailing ??
                (showCheck && selected == true
                    ? AppIcon(
                        shadcn.LucideIcons.check,
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : null),
          ),
        ),
      ),
    );
  }
}

/// A row with a non-interactive label and, optionally, its own trailing control.
class AppItemRow extends StatelessWidget {
  const AppItemRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    super.key,
  });

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      spacing: 12,
      children: [
        ?leading,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              DefaultTextStyle.merge(
                style: theme.textTheme.bodyLarge,
                child: title,
              ),
              if (subtitle != null)
                DefaultTextStyle.merge(
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  child: subtitle!,
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}
