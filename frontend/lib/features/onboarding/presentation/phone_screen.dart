import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/features/auth/presentation/auth_form_scaffold.dart';
import 'package:university_messenger/features/onboarding/presentation/welcome_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

const _nationalNumberLength = 10;
const _maxLocalNumberLength = _nationalNumberLength + 1;

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = ref.read(authControllerProvider);
    if (auth.state.isBusy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final phone = normalizeIranianPhone(_phoneController.text);
    await auth.requestOtp(phone);
  }

  @override
  Widget build(BuildContext context) {
    final showIntroduction = ref.watch(
      settingsControllerProvider.select(
        (settings) => settings.introductionSeen == false,
      ),
    );
    if (showIntroduction) {
      return Scaffold(
        body: SafeArea(
          child: WelcomeScreen(
            settingsAction: const AuthSettingsButton(),
            onFinish: ref.read(settingsControllerProvider).markIntroductionSeen,
          ),
        ),
      );
    }

    final l10n = context.l10n;
    return AuthFormScaffold(
      title: l10n.authWelcomeTitle,
      description: l10n.authWelcomeBody,
      child: _buildForm(context),
    );
  }

  Widget _buildForm(BuildContext context) {
    final l10n = context.l10n;
    final auth = ref.watch(authControllerProvider).state;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    const dialCode = _CountryCode();

    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteractionIfError,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InputDecorator(
            decoration: authFieldDecoration(
              context,
              label: l10n.phoneCountryLabel,
              readOnly: true,
            ),
            baseStyle: theme.textTheme.bodyLarge,
            child: Text(
              l10n.phoneCountryIran,
              style: theme.textTheme.bodyLarge,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _phoneController,
            enabled: !auth.isBusy,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
              TextInputFormatter.withFunction((_, value) {
                // Strip a pasted or autofilled country code before the length limit.
                if (!value.composing.isCollapsed ||
                    value.text.length <= _maxLocalNumberLength ||
                    !isValidIranianPhone(value.text)) {
                  return value;
                }
                final number = value.text.substring(
                  value.text.length - _nationalNumberLength,
                );
                return TextEditingValue(
                  text: number,
                  selection: TextSelection.collapsed(offset: number.length),
                );
              }),
            ],
            maxLength: _maxLocalNumberLength,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: authFieldDecoration(context, label: l10n.phoneLabel)
                .copyWith(
                  hintText: l10n.phoneHint,
                  hintTextDirection: TextDirection.ltr,
                  // Keep the dialing code at the left of the LTR phone number.
                  prefixIcon: rtl ? null : dialCode,
                  suffixIcon: rtl ? dialCode : null,
                ),
            validator: (value) =>
                isValidIranianPhone(value ?? '') ? null : l10n.invalidPhone,
            errorBuilder: (_, error) => Text(
              error,
              style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
            ),
            onFieldSubmitted: (_) => _submit(),
          ),
          if (auth.errorCode != null) ...[
            const SizedBox(height: 16),
            AuthError(message: localizedAuthError(l10n, auth.errorCode)),
          ],
          const SizedBox(height: 24),
          AuthPrimaryButton(
            label: l10n.sendCode,
            isLoading: auth.isBusy,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}

class _CountryCode extends StatelessWidget {
  const _CountryCode();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 18, right: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        textDirection: TextDirection.ltr,
        spacing: 10,
        children: [
          Text(
            '+98',
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          SizedBox(
            height: 20,
            width: 1,
            child: ColoredBox(color: theme.colorScheme.outlineVariant),
          ),
        ],
      ),
    );
  }
}
