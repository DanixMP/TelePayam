import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/features/settings/settings_screen.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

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
    final l10n = context.l10n;
    final auth = ref.watch(authControllerProvider).state;
    return AuthScaffold(
      title: l10n.authWelcomeTitle,
      description: l10n.authWelcomeBody,
      currentStep: 0,
      leading: const AuthStageIcon(shadcn.LucideIcons.smartphone),
      brandAction: AuthIconAction(
        icon: shadcn.LucideIcons.settings,
        tooltip: l10n.settings,
        onPressed: () => context.push(SettingsScreen.path),
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 18,
          children: [
            AuthTextField(
              label: l10n.phoneLabel,
              controller: _phoneController,
              placeholder: l10n.phoneHint,
              enabled: !auth.isBusy,
              autofocus: false,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              textDirection: TextDirection.ltr,
              autofillHints: const [AutofillHints.telephoneNumber],
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
              ],
              maxLength: 11,
              prefix: const _CountryCode(),
              validator: (value) =>
                  isValidIranianPhone(value ?? '') ? null : l10n.invalidPhone,
              onSubmitted: (_) => _submit(),
            ),
            if (auth.errorCode != null)
              AuthError(message: localizedAuthError(l10n, auth.errorCode)),
            AuthPrimaryButton(
              label: l10n.sendCode,
              icon: Icons.arrow_forward_rounded,
              isLoading: auth.isBusy,
              onPressed: _submit,
            ),
            const SizedBox(height: 2),
            AuthFootnote(
              icon: shadcn.LucideIcons.shieldCheck,
              message: l10n.termsNote,
            ),
          ],
        ),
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
      padding: const EdgeInsets.only(left: 16, right: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Text(
            '+98',
            textDirection: TextDirection.ltr,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          SizedBox(
            height: 24,
            width: 1,
            child: ColoredBox(color: theme.colorScheme.outlineVariant),
          ),
        ],
      ),
    );
  }
}
