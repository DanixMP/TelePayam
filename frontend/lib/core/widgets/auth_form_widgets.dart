import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

/// Semantic colour of an auth surface (icons, notices, status screens).
enum AuthTone { brand, success, warning, danger }

Color authToneColor(BuildContext context, AuthTone tone) {
  final theme = Theme.of(context);
  final tokens = theme.extension<AppTokens>();
  return switch (tone) {
    AuthTone.brand => theme.colorScheme.primary,
    AuthTone.success => tokens?.success ?? const Color(0xFF2E9E6B),
    AuthTone.warning => tokens?.warning ?? const Color(0xFFD98A1F),
    AuthTone.danger => theme.colorScheme.error,
  };
}

Duration _motion(BuildContext context, [int milliseconds = 220]) =>
    MediaQuery.disableAnimationsOf(context)
    ? Duration.zero
    : Duration(milliseconds: milliseconds);

/// Rounded tile with an icon. [illustrated] renders the large, haloed variant
/// used on status screens.
class AuthStageIcon extends StatelessWidget {
  const AuthStageIcon(
    this.icon, {
    this.illustrated = false,
    this.tone = AuthTone.brand,
    super.key,
  });

  final IconData icon;
  final bool illustrated;
  final AuthTone tone;

  @override
  Widget build(BuildContext context) {
    final color = authToneColor(context, tone);
    final side = illustrated ? 68.0 : 48.0;
    final tile = Container(
      width: side,
      height: side,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(illustrated ? 22 : 15),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: AppIcon(
        icon,
        size: illustrated ? AppIconSize.xl : AppIconSize.lg,
        color: color,
      ),
    );
    return ExcludeSemantics(
      child: illustrated
          ? SizedBox.square(
              dimension: 124,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 124,
                    height: 124,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.06),
                    ),
                  ),
                  Container(
                    width: 98,
                    height: 98,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.09),
                      border: Border.all(color: color.withValues(alpha: 0.14)),
                    ),
                  ),
                  tile,
                ],
              ),
            )
          : tile,
    );
  }
}

/// Tinted message box. [tone] selects the accent.
class AuthNotice extends StatelessWidget {
  const AuthNotice({
    required this.icon,
    required this.message,
    this.title,
    this.tone = AuthTone.brand,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? title;
  final AuthTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = authToneColor(context, tone);
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: dark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(AppRadius.control),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: AppIcon(icon, size: AppIconSize.md, color: color),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.6),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated error banner; collapses when [message] is null.
class AuthError extends StatelessWidget {
  const AuthError({required this.message, super.key});

  final String? message;

  @override
  Widget build(BuildContext context) => AnimatedSize(
    duration: _motion(context),
    alignment: Alignment.topCenter,
    child: message == null
        ? const SizedBox(width: double.infinity)
        : Semantics(
            liveRegion: true,
            child: AuthNotice(
              icon: Icons.error_outline_rounded,
              message: message!,
              tone: AuthTone.danger,
            ),
          ),
  );
}

/// Quiet one-line hint under a form.
class AuthFootnote extends StatelessWidget {
  const AuthFootnote({required this.icon, required this.message, super.key});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: AppIcon(icon, size: AppIconSize.sm, color: muted),
        ),
        Flexible(
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: muted,
              height: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

class AuthSection extends StatelessWidget {
  const AuthSection({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 14,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      child,
    ],
  );
}

class AuthFieldPair extends StatelessWidget {
  const AuthFieldPair({required this.first, required this.second, super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final inline =
          MediaQuery.sizeOf(context).width >= AuthScaffold.desktopBreakpoint &&
          constraints.maxWidth >= 408 &&
          MediaQuery.textScalerOf(context).scale(14) <= 19;
      return Flex(
        direction: inline ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: inline
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          inline ? Expanded(child: first) : first,
          inline ? Expanded(child: second) : second,
        ],
      );
    },
  );
}

InputDecoration authFieldDecoration(
  BuildContext context, {
  required String label,
  bool readOnly = false,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  return InputDecoration(
    labelText: label,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    filled: false,
    counterText: '',
    hintStyle: TextStyle(color: colors.onSurfaceVariant),
    enabledBorder: readOnly
        ? null
        : theme.inputDecorationTheme.enabledBorder?.copyWith(
            borderSide: BorderSide(color: colors.outline),
          ),
  );
}

/// Text input for authentication and registration forms. Participates in the
/// surrounding [Form] like a regular form field.
class AuthTextField extends StatelessWidget {
  const AuthTextField({
    required this.label,
    required this.controller,
    this.validator,
    this.placeholder,
    this.helper,
    this.prefix,
    this.suffix,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.textDirection,
    this.autofillHints,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.maxLength,
    this.autofocus = false,
    this.enabled = true,
    this.autocorrect = true,
    super.key,
  });

  final String label;
  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final String? placeholder;
  final String? helper;
  final Widget? prefix;
  final Widget? suffix;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextDirection? textDirection;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int? maxLength;
  final bool autofocus;
  final bool enabled;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    autofocus: autofocus,
    autocorrect: autocorrect,
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    textCapitalization: textCapitalization,
    textDirection: textDirection,
    textAlign: textDirection == TextDirection.ltr
        ? TextAlign.left
        : TextAlign.start,
    autofillHints: autofillHints,
    inputFormatters: inputFormatters,
    maxLength: maxLength,
    style: Theme.of(context).textTheme.bodyLarge,
    decoration: authFieldDecoration(context, label: label).copyWith(
      hintText: placeholder,
      helperText: helper,
      prefixIcon: prefix,
      suffixIcon: suffix,
    ),
    validator: validator,
    errorBuilder: (_, message) => Text(message),
    onChanged: onChanged,
    onFieldSubmitted: onSubmitted,
  );
}

/// Picker field that opens a bottom sheet of [options].
class AuthSelectField<T extends Object> extends StatelessWidget {
  const AuthSelectField({
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
    this.placeholder,
    this.validator,
    super.key,
  });

  final String label;
  final T? value;
  final Iterable<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T?>? onChanged;
  final String? placeholder;
  final FormFieldValidator<T>? validator;

  Future<void> _pick(BuildContext context, FormFieldState<T> field) async {
    final picked = await showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (sheetContext) => _OptionSheet<T>(
        title: label,
        options: options.toList(),
        selected: value,
        optionLabel: optionLabel,
      ),
    );
    if (picked == null || !field.mounted) return;
    field.didChange(picked);
    onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) => FormField<T>(
    initialValue: value,
    enabled: onChanged != null,
    validator: validator == null ? null : (_) => validator!(value),
    builder: (field) {
      final theme = Theme.of(context);
      final current = value;
      final text = current == null ? null : optionLabel(current);
      final enabled = onChanged != null;
      final VoidCallback? onTap = enabled ? () => _pick(context, field) : null;
      return Semantics(
        button: true,
        enabled: enabled,
        label: label,
        value: text,
        hint: field.errorText,
        liveRegion: field.hasError,
        onTap: onTap,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          excludeFromSemantics: true,
          onTap: onTap,
          child: ExcludeSemantics(
            child: InputDecorator(
              baseStyle: theme.textTheme.bodyLarge,
              isEmpty: text == null,
              decoration: authFieldDecoration(context, label: label).copyWith(
                hintText: placeholder,
                enabled: enabled,
                errorText: field.errorText,
                suffixIcon: AppIcon(
                  Icons.expand_more_rounded,
                  size: AppIconSize.md,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              child: Text(
                text ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _OptionSheet<T extends Object> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.optionLabel,
  });

  final String title;
  final List<T> options;
  final T? selected;
  final String Function(T) optionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              children: [
                for (final option in options)
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                    selected: option == selected,
                    selectedTileColor: scheme.primaryContainer,
                    title: Text(optionLabel(option)),
                    trailing: option == selected
                        ? AppIcon(
                            Icons.check_rounded,
                            size: AppIconSize.md,
                            color: scheme.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(option),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-width primary action with an inline loading state.
class AuthPrimaryButton extends StatelessWidget {
  const AuthPrimaryButton({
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      liveRegion: isLoading,
      child: FilledButton(
        onPressed: isLoading ? null : onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(56),
          elevation: 0,
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: isLoading
              ? scheme.primary
              : scheme.primary.withValues(alpha: 0.38),
          disabledForegroundColor: scheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          textStyle: theme.textTheme.labelLarge?.copyWith(
            fontSize: AppTextSize.body,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: AnimatedSwitcher(
          duration: _motion(context, 160),
          child: isLoading
              ? SizedBox.square(
                  key: const ValueKey('loading'),
                  dimension: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: scheme.onPrimary,
                    semanticsLabel: label,
                  ),
                )
              : Row(
                  key: const ValueKey('label'),
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    Flexible(child: Text(label, textAlign: TextAlign.center)),
                    if (icon != null) AppIcon(icon, size: AppIconSize.md),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Outlined secondary action matching [AuthPrimaryButton].
class AuthSecondaryButton extends StatelessWidget {
  const AuthSecondaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(AppSizes.button),
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        textStyle: theme.textTheme.labelLarge?.copyWith(
          fontSize: AppTextSize.body,
          fontWeight: FontWeight.w600,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          if (isLoading)
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (icon != null)
            AppIcon(icon, size: AppIconSize.md),
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
