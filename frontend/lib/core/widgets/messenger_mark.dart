import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

const _logoAsset = 'assets/Logo.svg';
const _logoBackground = Color(0xFF006EFC);
const _logoForeground = Color(0xFFFDFDFD);

class MessengerMark extends StatelessWidget {
  const MessengerMark({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SvgPicture.asset(
      _logoAsset,
      width: size,
      height: size,
      colorMapper: _LogoColorMapper(
        background: colors.primary,
        foreground: colors.onPrimary,
      ),
      semanticsLabel: context.l10n.appTitle,
    );
  }
}

class _LogoColorMapper extends ColorMapper {
  const _LogoColorMapper({required this.background, required this.foreground});

  final Color background;
  final Color foreground;

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    if (color.toARGB32() == _logoBackground.toARGB32()) return background;
    if (color.toARGB32() == _logoForeground.toARGB32()) return foreground;
    return color;
  }

  @override
  bool operator ==(Object other) =>
      other is _LogoColorMapper &&
      other.background == background &&
      other.foreground == foreground;

  @override
  int get hashCode => Object.hash(background, foreground);
}
