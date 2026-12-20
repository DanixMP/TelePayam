import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';

/// Style variants bundled from the SWM icon pack.
enum SwmIconStyle {
  broken('broken'),
  curved('curved'),
  outline('outline');

  const SwmIconStyle(this.folder);

  final String folder;
}

/// A bundled SWM icon (`assets/icons/swm`), tinted like a Material icon.
///
/// Use the file name without `.svg`, e.g. `SwmIcon('send-1')`.
class SwmIcon extends StatelessWidget {
  const SwmIcon(
    this.name, {
    this.size = AppIconSize.lg,
    this.color,
    this.style = SwmIconStyle.broken,
    super.key,
  });

  final String name;
  final double size;
  final Color? color;
  final SwmIconStyle style;

  @override
  Widget build(BuildContext context) {
    final resolved =
        color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurface;
    return SvgPicture.asset(
      'assets/icons/swm/${style.folder}/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(resolved, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
  }
}
