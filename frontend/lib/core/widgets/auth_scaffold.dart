import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/auth_theme.dart';
import 'package:university_messenger/core/widgets/messenger_mark.dart';
import 'package:university_messenger/core/widgets/verification_thread.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Shell for session restoration and account-status routes.
///
/// Wide screens get a dark brand panel beside the form; small screens get a
/// compact header, a segmented progress bar and the form directly on the page.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.description,
    required this.child,
    this.currentStep,
    this.leading,
    this.brandAction,
    this.centered = false,
    super.key,
  });

  static const desktopBreakpoint = 840.0;

  final String title;
  final String description;
  final Widget child;
  final int? currentStep;
  final Widget? leading;
  final Widget? brandAction;

  /// Centers the heading (used by status screens).
  final bool centered;

  @override
  Widget build(BuildContext context) => AuthTheme(
    child: Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth >= desktopBreakpoint
            ? _desktop(context)
            : _mobile(context, constraints.maxWidth),
      ),
    ),
  );

  Widget _content(BuildContext context, {required double titleSize}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (leading != null) ...[
          Align(
            alignment: centered
                ? Alignment.center
                : AlignmentDirectional.centerStart,
            child: leading,
          ),
          SizedBox(height: centered ? 12 : 20),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: centered ? TextAlign.center : TextAlign.start,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontSize: titleSize,
              fontWeight: FontWeight.w800,
              height: 1.35,
              letterSpacing: 0,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          description,
          textAlign: centered ? TextAlign.center : TextAlign.start,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.75,
          ),
        ),
        const SizedBox(height: 28),
        child,
      ],
    );
  }

  Widget _mobile(BuildContext context, double width) {
    final scheme = Theme.of(context).colorScheme;
    final wide = width >= 600;
    final gutter = width < 360 ? 16.0 : 24.0;
    final content = _content(context, titleSize: wide ? 30 : 26);
    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: _Aurora()),
        SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(gutter, 12, gutter, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 520 : 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TopBar(action: brandAction),
                    if (currentStep != null) ...[
                      const SizedBox(height: 24),
                      VerificationThread(
                        currentStep: currentStep!,
                        compact: true,
                      ),
                    ],
                    SizedBox(height: wide ? 32 : 28),
                    if (wide)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: scheme.outlineVariant),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 32,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: content,
                        ),
                      )
                    else
                      content,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _desktop(BuildContext context) => Row(
    // The brand panel stays on the left; text inside still follows the locale.
    textDirection: TextDirection.ltr,
    children: [
      Expanded(flex: 4, child: _BrandPanel(currentStep: currentStep)),
      Expanded(
        flex: 6,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const Positioned.fill(child: _Aurora()),
            SafeArea(
              left: false,
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 56,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: _content(context, titleSize: 32),
                  ),
                ),
              ),
            ),
            if (brandAction case final action?)
              Positioned(
                top: 0,
                right: 0,
                child: SafeArea(
                  left: false,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: action,
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({this.action});

  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Row(
      spacing: 12,
      children: [
        const _LogoTile(size: 44),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.authBrandName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                l10n.appTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (action != null) action!,
      ],
    );
  }
}

class _LogoTile extends StatelessWidget {
  const _LogoTile({required this.size, this.bordered = false});

  final double size;
  final bool bordered;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AuthTheme.navyMid, AuthTheme.navy],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: bordered
            ? Border.all(color: Colors.white.withValues(alpha: 0.14))
            : null,
      ),
      child: MessengerMark(size: size * 0.72),
    ),
  );
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color, required this.opacity});

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Soft blue glow behind the form side.
class _Aurora extends StatelessWidget {
  const _Aurora();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            top: -170,
            right: -110,
            child: _Glow(
              size: 440,
              color: AuthTheme.accent,
              opacity: dark ? 0.22 : 0.16,
            ),
          ),
          Positioned(
            top: 80,
            left: -190,
            child: _Glow(
              size: 380,
              color: const Color(0xFF7FB2F0),
              opacity: dark ? 0.10 : 0.14,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({this.currentStep});

  final int? currentStep;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF14375F), AuthTheme.navy],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
          const Positioned(
            top: -150,
            right: -120,
            child: _Glow(size: 440, color: AuthTheme.accent, opacity: 0.30),
          ),
          const Positioned(
            bottom: -190,
            left: -150,
            child: _Glow(size: 480, color: Color(0xFF2A6FB8), opacity: 0.24),
          ),
          SafeArea(
            right: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final pad = constraints.maxWidth >= 460 ? 48.0 : 28.0;
                return SingleChildScrollView(
                  primary: false,
                  padding: EdgeInsets.all(pad),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 420,
                        minHeight: math.max(
                          0.0,
                          constraints.maxHeight - pad * 2,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 32,
                        children: [
                          Row(
                            spacing: 14,
                            children: [
                              const _LogoTile(size: 52, bordered: true),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.authBrandName,
                                      style: theme.textTheme.titleLarge
                                          ?.copyWith(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    Text(
                                      l10n.appTitle,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: AuthTheme.brandMuted,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.welcomeTitle,
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w800,
                                  height: 1.4,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                l10n.welcomeBody,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: AuthTheme.brandText,
                                  height: 1.8,
                                ),
                              ),
                              const SizedBox(height: 36),
                              const _ChatHero(),
                            ],
                          ),
                          if (currentStep != null)
                            VerificationThread(currentStep: currentStep!)
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.07);
    for (var x = 16.0; x < size.width; x += 24) {
      for (var y = 16.0; y < size.height; y += 24) {
        canvas.drawCircle(Offset(x, y), 1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Abstract conversation preview: purely decorative.
class _ChatHero extends StatefulWidget {
  const _ChatHero();

  @override
  State<_ChatHero> createState() => _ChatHeroState();
}

class _ChatHeroState extends State<_ChatHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _reveal(double start, Widget child) {
    final curved = _controller.drive(
      CurveTween(
        curve: Interval(
          start,
          math.min(1.0, start + 0.4),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: curved.drive(
          Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        _reveal(
          0,
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(AppRadius.surface),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    const AppIcon(
                      shadcn.LucideIcons.shieldCheck,
                      size: AppIconSize.sm,
                      color: Color(0xFF5BD6A0),
                    ),
                    Container(
                      width: 56,
                      height: 7,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _reveal(
          0.18,
          const _HeroRow(
            icon: shadcn.LucideIcons.graduationCap,
            bars: [0.85, 0.55],
          ),
        ),
        _reveal(
          0.36,
          const Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FractionallySizedBox(
              widthFactor: 0.62,
              child: _Bubble(outgoing: true, bars: [0.8, 0.5]),
            ),
          ),
        ),
        _reveal(
          0.54,
          const _HeroRow(icon: shadcn.LucideIcons.bookOpen, bars: [0.95, 0.4]),
        ),
      ],
    ),
  );
}

class _HeroRow extends StatelessWidget {
  const _HeroRow({required this.icon, required this.bars});

  final IconData icon;
  final List<double> bars;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 10,
    children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2F6AA3), Color(0xFF1E4670)],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: AppIcon(icon, size: AppIconSize.md, color: AuthTheme.brandText),
      ),
      Expanded(
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: 0.75,
            child: _Bubble(bars: bars),
          ),
        ),
      ),
    ],
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.bars, this.outgoing = false});

  final List<double> bars;
  final bool outgoing;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: outgoing ? null : Colors.white.withValues(alpha: 0.09),
      gradient: outgoing
          ? const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AuthTheme.accent, Color(0xFF2D6FD0)],
            )
          : null,
      border: outgoing
          ? null
          : Border.all(color: Colors.white.withValues(alpha: 0.15)),
      borderRadius: BorderRadiusDirectional.only(
        topStart: const Radius.circular(18),
        topEnd: const Radius.circular(18),
        bottomStart: Radius.circular(outgoing ? 18 : 6),
        bottomEnd: Radius.circular(outgoing ? 6 : 18),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final factor in bars)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: factor,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                      alpha: outgoing ? 0.85 : 0.34,
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          if (outgoing)
            const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: AppIcon(
                Icons.done_all_rounded,
                size: AppIconSize.xs,
                color: Colors.white,
              ),
            ),
        ],
      ),
    ),
  );
}
