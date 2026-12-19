import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';

/// Shadcn inputs that participate in the surrounding Flutter Form.
class AppTextFormField extends StatelessWidget {
  const AppTextFormField({
    required this.label,
    this.controller,
    this.initialValue,
    this.validator,
    this.placeholder,
    this.description,
    this.errorText,
    this.leading,
    this.trailing,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.textDirection,
    this.autofillHints = const [],
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.minLines,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
    this.enabled = true,
    this.readOnly = false,
    this.autocorrect = true,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? initialValue;
  final FormFieldValidator<String>? validator;
  final String? placeholder;
  final String? description;
  final String? errorText;
  final Widget? leading;
  final Widget? trailing;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final TextDirection? textDirection;
  final Iterable<String> autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final int? minLines;
  final int? maxLines;
  final int? maxLength;
  final bool autofocus;
  final bool enabled;
  final bool readOnly;
  final bool autocorrect;

  @override
  Widget build(BuildContext context) => FormField<String>(
    initialValue: controller?.text ?? initialValue,
    enabled: enabled,
    validator: validator == null
        ? null
        : (value) => validator!(controller?.text ?? value),
    builder: (field) {
      final input = shadcn.TextField(
        controller: controller,
        initialValue: initialValue,
        enabled: enabled,
        readOnly: readOnly,
        autocorrect: autocorrect,
        onTap: onTap,
        autofocus: autofocus,
        placeholder: placeholder == null ? null : Text(placeholder!),
        keyboardType: keyboardType,
        textInputAction: textInputAction,
        textCapitalization: textCapitalization,
        textDirection: textDirection,
        autofillHints: autofillHints,
        inputFormatters: inputFormatters,
        onChanged: (value) {
          field.didChange(value);
          onChanged?.call(value);
        },
        onSubmitted: onSubmitted,
        minLines: minLines,
        maxLines: maxLines,
        maxLength: maxLength,
        features: [
          if (leading != null) shadcn.InputLeadingFeature(leading!),
          if (trailing != null) shadcn.InputTrailingFeature(trailing!),
        ],
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      );
      return _FieldLayout(
        label: label,
        description: description,
        error: errorText ?? field.errorText,
        child: textDirection == null
            ? input
            : Directionality(textDirection: textDirection!, child: input),
      );
    },
  );
}

class AppSelect<T extends Object> extends StatelessWidget {
  const AppSelect({
    required this.label,
    required this.value,
    required this.options,
    required this.optionLabel,
    required this.onChanged,
    this.description,
    this.placeholder,
    this.validator,
    super.key,
  });

  final String label;
  final T? value;
  final Iterable<T> options;
  final String Function(T) optionLabel;
  final ValueChanged<T?>? onChanged;
  final String? description;
  final String? placeholder;
  final FormFieldValidator<T>? validator;

  @override
  Widget build(BuildContext context) => FormField<T>(
    initialValue: value,
    enabled: onChanged != null,
    validator: validator == null ? null : (_) => validator!(value),
    builder: (field) => _FieldLayout(
      label: label,
      description: description,
      error: field.errorText,
      child: shadcn.Select<T>(
        value: value,
        constraints: const BoxConstraints(minHeight: AppSizes.button),
        placeholder: ExcludeSemantics(child: Text(placeholder ?? label)),
        onChanged: onChanged == null
            ? null
            : (selection) {
                field.didChange(selection);
                onChanged!(selection);
              },
        itemBuilder: (_, option) => Text(
          optionLabel(option),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        popup: (context) => shadcn.SelectPopup<T>(
          items: shadcn.SelectItemList(
            children: [
              for (final option in options)
                shadcn.SelectItemButton<T>(
                  value: option,
                  child: Text(optionLabel(option)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _FieldLayout extends StatelessWidget {
  const _FieldLayout({
    required this.label,
    required this.child,
    this.description,
    this.error,
  });

  final String label;
  final Widget child;
  final String? description;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final supportingText = error ?? description;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        ExcludeSemantics(child: Text(label, style: theme.textTheme.labelLarge)),
        Semantics(label: label, child: child),
        if (supportingText != null)
          Semantics(
            liveRegion: error != null,
            child: Text(
              supportingText,
              style: theme.textTheme.bodySmall?.copyWith(
                color: error == null
                    ? theme.colorScheme.onSurfaceVariant
                    : theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}
