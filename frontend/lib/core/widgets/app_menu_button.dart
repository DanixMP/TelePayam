import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class AppMenuButton<T extends Object> extends StatelessWidget {
  const AppMenuButton({
    required this.tooltip,
    required this.icon,
    required this.items,
    required this.onSelected,
    super.key,
  });

  final String tooltip;
  final Widget icon;
  final List<({T value, IconData icon, String label})> items;
  final ValueChanged<T>? onSelected;

  Future<void> _open(BuildContext context) async {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final selected = await shadcn
        .showDropdown<T>(
          context: context,
          alignment: AlignmentDirectional.topEnd,
          anchorAlignment: AlignmentDirectional.bottomEnd,
          consumeOutsideTaps: true,
          showDuration: reduceMotion ? Duration.zero : null,
          dismissDuration: reduceMotion ? Duration.zero : null,
          builder: (context) => shadcn.DropdownMenu(
            children: [
              for (final item in items)
                shadcn.MenuButton(
                  autoClose: false,
                  onPressed: (context) =>
                      shadcn.closeOverlay(context, item.value),
                  leading: AppIcon(item.icon, size: AppIconSize.md),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: 1,
                      child: Text(item.label),
                    ),
                  ),
                ),
            ],
          ),
        )
        .future;
    if (context.mounted && selected != null) onSelected?.call(selected);
  }

  @override
  Widget build(BuildContext context) => AppIconButton(
    tooltip: tooltip,
    icon: icon,
    onPressed: onSelected == null ? null : () => _open(context),
  );
}
