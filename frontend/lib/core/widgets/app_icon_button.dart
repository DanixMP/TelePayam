import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/l10n/localization_extensions.dart';

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.style = const shadcn.ButtonStyle.ghost(
      shape: shadcn.ButtonShape.circle,
      density: shadcn.ButtonDensity.icon,
    ),
    this.size = 48,
    super.key,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final shadcn.AbstractButtonStyle style;
  final double size;

  @override
  Widget build(BuildContext context) {
    final button = SizedBox.square(
      dimension: size,
      child: shadcn.Button(
        style: style,
        disableTransition: MediaQuery.disableAnimationsOf(context),
        onPressed: onPressed,
        child: icon,
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class AppBackButton extends StatelessWidget {
  const AppBackButton({this.onPressed, super.key});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => AppIconButton(
    icon: const BackButtonIcon(),
    tooltip: context.l10n.back,
    onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
  );
}
