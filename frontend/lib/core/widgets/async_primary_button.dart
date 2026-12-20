import 'package:flutter/widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class AsyncPrimaryButton extends StatefulWidget {
  const AsyncPrimaryButton({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;

  @override
  State<AsyncPrimaryButton> createState() => _AsyncPrimaryButtonState();
}

class _AsyncPrimaryButtonState extends State<AsyncPrimaryButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<Animation<double>> _dotOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    final curve = Curves.easeInOut;
    _dotOpacity = List.generate(3, (index) {
      final start = index * 0.3;
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Interval(start, (start + 0.35).clamp(0.0, 1.0), curve: curve),
        ),
      );
    });
    if (widget.isLoading) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant AsyncPrimaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLoading && !oldWidget.isLoading) {
      _controller.repeat();
    } else if (!widget.isLoading && oldWidget.isLoading) {
      _controller.stop();
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildLoadingDots(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final opacity = reduceMotion ? 1.0 : _dotOpacity[index].value;
        return AnimatedBuilder(
          animation: _dotOpacity[index],
          builder: (_, child) => Opacity(
            opacity: opacity,
            child: Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: IconTheme.of(context).color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.button),
      child: shadcn.PrimaryButton(
        onPressed: widget.isLoading ? null : widget.onPressed,
        alignment: Alignment.center,
        disableTransition: MediaQuery.disableAnimationsOf(context),
        leading: null,
        trailing: !widget.isLoading && widget.icon != null
            ? AppIcon(widget.icon, size: AppIconSize.md)
            : null,
        child: widget.isLoading
            ? Semantics(
                label: widget.label,
                liveRegion: true,
                child: ExcludeSemantics(child: _buildLoadingDots(context)),
              )
            : Text(widget.label, textAlign: TextAlign.center),
      ),
    );
  }
}
