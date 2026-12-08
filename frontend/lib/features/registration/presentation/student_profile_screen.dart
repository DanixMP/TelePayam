import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class StudentProfileScreen extends ConsumerStatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  ConsumerState<StudentProfileScreen> createState() =>
      _StudentProfileScreenState();
}

class _StudentProfileScreenState extends ConsumerState<StudentProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _nationalId;
  late final TextEditingController _department;
  late final TextEditingController _universityId;
  String _degree = 'BSc';

  @override
  void initState() {
    super.initState();
    final state = ref.read(authControllerProvider).state;
    final account = state.account;
    final draft = state.studentDraft;
    _firstName = TextEditingController(
      text: draft?.firstName ?? account?.firstName,
    );
    _lastName = TextEditingController(
      text: draft?.lastName ?? account?.lastName,
    );
    _nationalId = TextEditingController(text: draft?.nationalId);
    _department = TextEditingController(text: draft?.department);
    _universityId = TextEditingController(text: draft?.universityId);
    _degree = draft?.degree ?? 'BSc';
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _nationalId.dispose();
    _department.dispose();
    _universityId.dispose();
    super.dispose();
  }

  void _review() {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    ref
        .read(authControllerProvider)
        .stageStudentProfile(
          StudentProfileDraft(
            firstName: _firstName.text.trim(),
            lastName: _lastName.text.trim(),
            nationalId: asciiDigits(_nationalId.text),
            degree: _degree,
            department: _department.text.trim(),
            universityId: _universityId.text.trim(),
          ),
        );
    context.go('/register/student/review');
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty)
      ? context.l10n.requiredField
      : null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = ref.watch(authControllerProvider).state;
    final note = state.account?.correctionNote?.trim();
    final correcting = note != null && note.isNotEmpty;
    return AuthScaffold(
      title: correcting ? l10n.correctionTitle : l10n.studentProfileTitle,
      description: correcting ? l10n.correctionBody : l10n.studentProfileBody,
      currentStep: 2,
      leading: const AuthStageIcon(shadcn.LucideIcons.graduationCap),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteractionIfError,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 28,
          children: [
            if (correcting)
              AuthNotice(
                icon: shadcn.LucideIcons.messageSquare,
                title: l10n.authCorrectionNote,
                message: note,
                tone: AuthTone.warning,
              ),
            AuthSection(
              icon: shadcn.LucideIcons.idCard,
              title: l10n.authPersonalDetails,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  AuthFieldPair(
                    first: AuthTextField(
                      controller: _firstName,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      label: l10n.firstName,
                      validator: _required,
                    ),
                    second: AuthTextField(
                      controller: _lastName,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      label: l10n.lastName,
                      validator: _required,
                    ),
                  ),
                  AuthTextField(
                    textDirection: TextDirection.ltr,
                    controller: _nationalId,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                      LengthLimitingTextInputFormatter(10),
                    ],
                    label: l10n.nationalId,
                    placeholder: l10n.nationalIdHint,
                    validator: (value) => isValidIranianNationalId(value ?? '')
                        ? null
                        : l10n.invalidNationalId,
                  ),
                ],
              ),
            ),
            AuthSection(
              icon: shadcn.LucideIcons.graduationCap,
              title: l10n.authAcademicDetails,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  AuthFieldPair(
                    first: AuthSelectField<String>(
                      value: _degree,
                      label: l10n.degree,
                      options: const ['BSc', 'MSc', 'PhD', 'other'],
                      optionLabel: (degree) => localizedDegree(l10n, degree),
                      onChanged: (value) =>
                          setState(() => _degree = value ?? _degree),
                    ),
                    second: AuthTextField(
                      controller: _department,
                      textInputAction: TextInputAction.next,
                      label: l10n.department,
                      validator: _required,
                    ),
                  ),
                  AuthTextField(
                    textDirection: TextDirection.ltr,
                    controller: _universityId,
                    textInputAction: TextInputAction.done,
                    label: l10n.universityId,
                    validator: _required,
                    onSubmitted: (_) => _review(),
                  ),
                ],
              ),
            ),
            AuthPrimaryButton(
              label: l10n.continueLabel,
              icon: Icons.arrow_forward_rounded,
              onPressed: _review,
            ),
          ],
        ),
      ),
    );
  }
}
