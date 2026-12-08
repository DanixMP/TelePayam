import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/auth_form_widgets.dart';
import 'package:university_messenger/core/widgets/auth_scaffold.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class RegistrationReviewScreen extends ConsumerWidget {
  const RegistrationReviewScreen({required this.role, super.key});

  final UserRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.watch(authControllerProvider);
    final state = controller.state;
    final isStudent = role == UserRole.student;
    final student = state.studentDraft;
    final professor = state.professorDraft;
    final validDraft = isStudent ? student != null : professor != null;
    final editPath = isStudent ? '/register/student' : '/register/professor';

    return AuthScaffold(
      title: l10n.reviewTitle,
      description: isStudent
          ? l10n.studentReviewBody
          : l10n.professorReviewBody,
      currentStep: 2,
      leading: const AuthStageIcon(shadcn.LucideIcons.clipboardCheck),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (validDraft) ...[
            AuthSection(
              icon: shadcn.LucideIcons.idCard,
              title: l10n.authPersonalDetails,
              child: _ReviewDetails(
                rows: [
                  _ReviewRow(
                    label: l10n.firstName,
                    value: isStudent
                        ? student!.firstName
                        : professor!.firstName,
                  ),
                  _ReviewRow(
                    label: l10n.lastName,
                    value: isStudent ? student!.lastName : professor!.lastName,
                  ),
                  if (isStudent)
                    _ReviewRow(
                      label: l10n.nationalId,
                      value: maskNationalId(student!.nationalId),
                      forceLtr: true,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            AuthSection(
              icon: shadcn.LucideIcons.graduationCap,
              title: l10n.authAcademicDetails,
              child: _ReviewDetails(
                rows: isStudent
                    ? [
                        _ReviewRow(
                          label: l10n.degree,
                          value: localizedDegree(l10n, student!.degree),
                        ),
                        _ReviewRow(
                          label: l10n.department,
                          value: student.department,
                        ),
                        _ReviewRow(
                          label: l10n.universityId,
                          value: student.universityId,
                          forceLtr: true,
                        ),
                      ]
                    : [
                        _ReviewRow(
                          label: l10n.department,
                          value: professor!.department,
                        ),
                        _ReviewRow(
                          label: l10n.academicTitle,
                          value: professor.title,
                        ),
                      ],
              ),
            ),
          ] else
            AuthNotice(
              icon: shadcn.LucideIcons.info,
              message: l10n.authMissingDraft,
            ),
          if (state.errorCode != null) ...[
            const SizedBox(height: 16),
            AuthError(message: localizedAuthError(l10n, state.errorCode)),
          ],
          const SizedBox(height: 28),
          AuthPrimaryButton(
            label: isStudent ? l10n.submitForReview : l10n.activateProfile,
            icon: Icons.check_rounded,
            isLoading: state.isBusy,
            onPressed: validDraft
                ? () async {
                    if (controller.state.isBusy) return;
                    if (isStudent) {
                      await controller.submitStudentProfile();
                    } else {
                      await controller.submitProfessorProfile();
                    }
                  }
                : null,
          ),
          const SizedBox(height: 8),
          AuthSecondaryButton(
            label: l10n.authBackToEdit,
            icon: shadcn.LucideIcons.pencil,
            onPressed: state.isBusy ? null : () => context.go(editPath),
          ),
        ],
      ),
    );
  }
}

class _ReviewDetails extends StatelessWidget {
  const _ReviewDetails({required this.rows});

  final List<_ReviewRow> rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i != 0) const Divider(height: 1),
            rows[i],
          ],
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.label,
    required this.value,
    this.forceLtr = false,
  });

  final String label;
  final String value;
  final bool forceLtr;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final direction = Directionality.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack =
              constraints.maxWidth < 260 ||
              MediaQuery.textScalerOf(context).scale(14) > 19;
          final labelText = Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );
          final alignRight = stack
              ? direction == TextDirection.rtl
              : direction == TextDirection.ltr;
          final valueText = Text(
            value,
            textDirection: forceLtr ? TextDirection.ltr : direction,
            textAlign: alignRight ? TextAlign.right : TextAlign.left,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          );
          return stack
              ? Column(
                  spacing: 4,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [labelText, valueText],
                )
              : Row(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(child: labelText),
                    Expanded(child: valueText),
                  ],
                );
        },
      ),
    );
  }
}
