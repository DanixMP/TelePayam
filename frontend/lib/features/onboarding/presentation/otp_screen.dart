import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pinput/pinput.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/features/auth/presentation/auth_form_scaffold.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

const _codeLength = 6;

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _codeController = TextEditingController();
  Timer? _timer;
  var _seconds = 0;
  var _incompleteCode = false;
  var _resending = false;

  @override
  void initState() {
    super.initState();
    _seconds = ref.read(authControllerProvider).state.retryAfter;
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (_seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _seconds--);
      if (_seconds == 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    final controller = ref.read(authControllerProvider);
    if (controller.state.isBusy) return;
    if (_codeController.text.length != _codeLength) {
      setState(() => _incompleteCode = true);
      return;
    }
    FocusScope.of(context).unfocus();
    await controller.verifyOtp(asciiDigits(_codeController.text));
  }

  Future<void> _resend() async {
    final controller = ref.read(authControllerProvider);
    final phone = controller.state.phone;
    if (phone == null || controller.state.isBusy || _seconds != 0) return;
    setState(() {
      _resending = true;
      _incompleteCode = false;
    });
    final sent = await controller.requestOtp(phone);
    if (!mounted) return;
    setState(() {
      _resending = false;
      if (sent) _seconds = controller.state.retryAfter;
    });
    if (sent) _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final controller = ref.watch(authControllerProvider);
    final auth = controller.state;
    final phone = auth.phone ?? '';
    final suffix = phone.length >= 4 ? phone.substring(phone.length - 4) : '';
    final description = l10n.otpBody(
      '\u2066+98\u00a0•••\u00a0•••\u00a0$suffix\u2069',
    );
    final error = _incompleteCode
        ? l10n.invalidCode
        : localizedAuthError(l10n, auth.errorCode);
    return AuthFormScaffold(
      title: l10n.otpTitle,
      description: description,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _VerificationCodeField(
            label: l10n.codeLabel,
            controller: _codeController,
            enabled: !auth.isBusy,
            hasError: _incompleteCode || auth.errorCode == 'otp_invalid',
            onChanged: (_) {
              if (_incompleteCode) setState(() => _incompleteCode = false);
            },
            onSubmitted: (_) => _verify(),
          ),
          if (auth.developmentCode case final code?)
            AuthNotice(
              icon: shadcn.LucideIcons.terminal,
              message: l10n.developmentCode('\u2066$code\u2069'),
            ),
          if (auth.errorCode == 'account_blocked' && !_incompleteCode)
            Semantics(
              liveRegion: true,
              child: AuthNotice(
                icon: shadcn.LucideIcons.lockKeyhole,
                title: l10n.blockedTitle,
                message: l10n.blockedBody,
                tone: AuthTone.danger,
              ),
            )
          else if (error != null)
            AuthError(message: error),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AuthPrimaryButton(
              label: l10n.verify,
              isLoading: auth.isBusy && !_resending,
              onPressed: auth.isBusy ? null : _verify,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(
                  disabledForegroundColor: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant,
                ),
                onPressed: _seconds == 0 && !auth.isBusy ? _resend : null,
                icon: _resending
                    ? const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const AppIcon(
                        shadcn.LucideIcons.rotateCw,
                        size: AppIconSize.sm,
                      ),
                label: Text(
                  _seconds == 0 ? l10n.resendCode : l10n.resendIn(_seconds),
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : controller.restartPhoneEntry,
                child: Text(l10n.changePhone, textAlign: TextAlign.center),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Six-digit code entry built on Pinput. Pinput keeps paste, selection and
/// OTP autofill working across the whole code.
class _VerificationCodeField extends StatelessWidget {
  const _VerificationCodeField({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.hasError,
    required this.onChanged,
    required this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Semantics(
          label: label,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final gap = constraints.maxWidth < 300 ? 6.0 : 8.0;
                final pinWidth =
                    (constraints.maxWidth - gap * (_codeLength - 1)) /
                    _codeLength;
                final defaultPinTheme = PinTheme(
                  width: pinWidth,
                  height: 60,
                  textStyle: theme.textTheme.titleLarge!.copyWith(
                    height: 1.2,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    border: Border.all(color: scheme.outline),
                  ),
                );
                return MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.5,
                  child: Pinput(
                    length: _codeLength,
                    controller: controller,
                    enabled: enabled,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    closeKeyboardWhenCompleted: false,
                    mainAxisAlignment: MainAxisAlignment.start,
                    separatorBuilder: (_) => SizedBox(width: gap),
                    isCursorAnimationEnabled: false,
                    cursor: SizedBox(
                      height: 22,
                      width: 2,
                      child: ColoredBox(color: scheme.primary),
                    ),
                    animationDuration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 160),
                    pinAnimationType: reduceMotion
                        ? PinAnimationType.none
                        : PinAnimationType.fade,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                      TextInputFormatter.withFunction(
                        (_, value) =>
                            value.copyWith(text: asciiDigits(value.text)),
                      ),
                    ],
                    defaultPinTheme: defaultPinTheme,
                    focusedPinTheme: defaultPinTheme.copyDecorationWith(
                      border: Border.all(color: scheme.primary, width: 2),
                    ),
                    disabledPinTheme: defaultPinTheme.copyDecorationWith(
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    errorPinTheme: defaultPinTheme.copyDecorationWith(
                      border: Border.all(color: scheme.error, width: 2),
                    ),
                    forceErrorState: hasError,
                    onChanged: onChanged,
                    onSubmitted: onSubmitted,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
