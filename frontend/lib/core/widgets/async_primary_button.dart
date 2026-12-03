import 'package:flutter/widgets.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;

class AsyncPrimaryButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 52),
      child: shadcn.PrimaryButton(
        onPressed: isLoading ? null : onPressed,
        alignment: Alignment.center,
        disableTransition: MediaQuery.disableAnimationsOf(context),
        leading: isLoading
            ? Builder(
                builder: (context) => shadcn.CircularProgressIndicator(
                  size: 18,
                  color: IconTheme.of(context).color,
                ),
              )
            : null,
        trailing: !isLoading && icon != null ? Icon(icon, size: 20) : null,
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
