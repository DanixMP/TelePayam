import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/reports/data/reports_api.dart';
import 'package:university_messenger/features/reports/domain/report_models.dart';
import 'package:university_messenger/features/reports/presentation/report_ui.dart';
import 'package:university_messenger/features/reports/report_strings.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class ModeratorReportScreen extends ConsumerStatefulWidget {
  const ModeratorReportScreen({required this.initialReport, super.key});

  final ReportRecord initialReport;

  @override
  ConsumerState<ModeratorReportScreen> createState() =>
      _ModeratorReportScreenState();
}

class _ModeratorReportScreenState extends ConsumerState<ModeratorReportScreen> {
  late ReportRecord _report = widget.initialReport;
  List<ReportEvidenceMessage>? _evidence;
  Object? _actionError;
  Object? _evidenceError;
  bool _claiming = false;
  bool _loadingEvidence = false;
  bool _resolving = false;
  bool _autoEvidenceRequested = false;

  String? get _accountId => ref.read(authControllerProvider).state.account?.id;

  bool get _isMine => _report.assignedTo == _accountId;

  Future<void> _claim() async {
    setState(() {
      _claiming = true;
      _actionError = null;
    });
    try {
      final report = await ReportsApi(ref.read(apiClientProvider))
          .claimReport(_report.id);
      if (!mounted) return;
      setState(() {
        _report = report;
        _claiming = false;
      });
      await _loadEvidence();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError = error;
        _claiming = false;
      });
    }
  }

  Future<void> _loadEvidence() async {
    if (!_isMine || _report.conversationId == null) return;
    setState(() {
      _loadingEvidence = true;
      _evidenceError = null;
    });
    try {
      final evidence = await ReportsApi(ref.read(apiClientProvider))
          .listEvidence(_report.id);
      if (!mounted) return;
      setState(() {
        _evidence = evidence;
        _loadingEvidence = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _evidenceError = error;
        _loadingEvidence = false;
      });
    }
  }

  Future<void> _showResolveSheet() async {
    final draft = await showModalBottomSheet<_ResolutionDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ResolveSheet(report: _report),
    );
    if (draft == null || !mounted) return;
    setState(() {
      _resolving = true;
      _actionError = null;
    });
    try {
      final report = await ReportsApi(ref.read(apiClientProvider))
          .resolveReport(
            reportId: _report.id,
            outcome: draft.outcome,
            note: draft.note,
          );
      if (!mounted) return;
      setState(() {
        _report = report;
        _evidence = null;
        _resolving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.reportReportResolved)),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _actionError = error;
        _resolving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = ref.watch(authControllerProvider).state.account;
    if (account?.role != UserRole.moderator) {
      return Scaffold(
        appBar: IslandAppBar(title: Text(l10n.reportReportDetails)),
        body: SafeArea(
          child: ReportEmptyState(
            icon: Icons.lock_outline_rounded,
            title: l10n.reportModerationAccessTitle,
            body: l10n.reportModerationAccessBody,
          ),
        ),
      );
    }
    if (_isMine &&
        _report.status == ReportStatus.assigned &&
        _report.conversationId != null &&
        !_autoEvidenceRequested) {
      _autoEvidenceRequested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadEvidence();
      });
    }
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.reportReportDetails)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ReportSummary(report: _report),
                  if (_actionError != null) ...[
                    const SizedBox(height: 16),
                    ReportErrorPanel(
                      message: reportErrorText(l10n, _actionError!),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (_report.status == ReportStatus.open &&
                      _report.assignedTo == null)
                    _ClaimPanel(loading: _claiming, onClaim: _claim)
                  else if (!_isMine && _report.status == ReportStatus.assigned)
                    ReportErrorPanel(message: l10n.reportAssignedElsewhere),
                  if (_report.status == ReportStatus.resolved ||
                      _report.status == ReportStatus.dismissed) ...[
                    _ResolvedPanel(report: _report),
                  ] else ...[
                    const SizedBox(height: 24),
                    _EvidenceHeader(reportId: _report.id),
                    const SizedBox(height: 12),
                    _buildEvidence(context),
                    if (_isMine) ...[
                      const SizedBox(height: 24),
                      shadcn.PrimaryButton(
                        onPressed: _resolving ? null : _showResolveSheet,
                        leading: _resolving
                            ? const SizedBox.square(
                                dimension: 20,
                                child: shadcn.CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const AppIcon(
                                Icons.task_alt_rounded,
                                size: AppIconSize.md,
                              ),
                        child: Text(
                          _resolving
                              ? l10n.reportResolvingReport
                              : l10n.reportResolveReport,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEvidence(BuildContext context) {
    final l10n = context.l10n;
    if (_report.conversationId == null) {
      return ReportEmptyState(
        icon: Icons.comments_disabled_outlined,
        title: l10n.reportEvidenceTitle,
        body: l10n.reportNoConversationEvidence,
      );
    }
    if (!_isMine) {
      return ReportEmptyState(
        icon: Icons.lock_outline_rounded,
        title: l10n.reportEvidenceTitle,
        body: l10n.reportEvidenceAfterClaim,
      );
    }
    if (_loadingEvidence && _evidence == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Semantics(
            label: l10n.reportLoadingEvidence,
            child: const shadcn.CircularProgressIndicator(),
          ),
        ),
      );
    }
    if (_evidenceError != null && _evidence == null) {
      return ReportErrorPanel(
        message: reportErrorText(l10n, _evidenceError!),
        onRetry: _loadEvidence,
      );
    }
    final evidence = _evidence ?? const <ReportEvidenceMessage>[];
    if (evidence.isEmpty) {
      return ReportEmptyState(
        icon: Icons.chat_bubble_outline_rounded,
        title: l10n.reportEvidenceTitle,
        body: l10n.reportNoEvidenceMessages,
      );
    }
    return Column(
      children: [
        if (_evidenceError != null) ...[
          ReportErrorPanel(
            message: reportErrorText(l10n, _evidenceError!),
            onRetry: _loadEvidence,
          ),
          const SizedBox(height: 10),
        ],
        for (final message in evidence) ...[
          _EvidenceMessageTile(
            message: message,
            reported: message.id == _report.messageId,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _ReportSummary extends StatelessWidget {
  const _ReportSummary({required this.report});

  final ReportRecord report;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final note = report.note?.isNotEmpty == true
        ? report.note!
        : l10n.reportNoNote;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                reportReasonLabel(l10n, report.reason),
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            shadcn.SecondaryBadge(
              child: Text(reportStatusLabel(l10n, report.status)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ReportDetailRow(
          label: l10n.reportReportId,
          value: report.id,
          forceLtr: true,
        ),
        ReportDetailRow(
          label: l10n.reportReporterId,
          value: report.reporterId,
          forceLtr: true,
        ),
        ReportDetailRow(
          label: l10n.reportTarget,
          value: reportTargetLabel(l10n, report.targetType),
        ),
        ReportDetailRow(
          label: l10n.reportTargetId,
          value: report.targetId,
          forceLtr: true,
        ),
        if (report.conversationId case final id?)
          ReportDetailRow(
            label: l10n.reportConversationId,
            value: id,
            forceLtr: true,
          ),
        if (report.messageId case final id?)
          ReportDetailRow(
            label: l10n.reportMessageId,
            value: id,
            forceLtr: true,
          ),
        ReportDetailRow(
          label: l10n.submitted,
          value: reportDateTime(context, report.createdAt),
        ),
        const SizedBox(height: 14),
        Text(
          l10n.reportReportNote,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Directionality(
          textDirection: reportTextDirection(note),
          child: Text(
            note,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45),
          ),
        ),
      ],
    );
  }
}

class _ClaimPanel extends StatelessWidget {
  const _ClaimPanel({required this.loading, required this.onClaim});

  final bool loading;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return shadcn.Card(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.reportClaimBody,
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.45),
          ),
          const SizedBox(height: 14),
          shadcn.PrimaryButton(
            onPressed: loading ? null : onClaim,
            leading: loading
                ? const SizedBox.square(
                    dimension: 20,
                    child: shadcn.CircularProgressIndicator(strokeWidth: 2),
                  )
                : const AppIcon(
                    Icons.assignment_ind_outlined,
                    size: AppIconSize.md,
                  ),
            child: Text(
              loading ? l10n.reportClaimingReport : l10n.reportClaimReport,
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceHeader extends StatelessWidget {
  const _EvidenceHeader({required this.reportId});

  final String reportId;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(
            Icons.policy_outlined,
            size: AppIconSize.md,
            color: scheme.onTertiaryContainer,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${context.l10n.reportEvidenceAccess} \u2066#${shortIdentifier(reportId)}\u2069',
                  style: TextStyle(
                    color: scheme.onTertiaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  context.l10n.reportEvidenceAccessBody,
                  style: TextStyle(
                    color: scheme.onTertiaryContainer,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EvidenceMessageTile extends StatelessWidget {
  const _EvidenceMessageTile({required this.message, required this.reported});

  final ReportEvidenceMessage message;
  final bool reported;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final sequence = NumberFormat.decimalPattern(l10n.localeName)
        .format(message.sequence);
    final body = message.deletedAt == null
        ? message.body ??
              '${l10n.reportMessageType}: ${localizedMessageType(l10n, message.type)}'
        : l10n.messageDeleted;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: reported ? scheme.primaryContainer : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (reported)
                Text(
                  l10n.reportReportedMessage,
                  style: TextStyle(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              Text(
                '${l10n.reportSender}: \u2066${shortIdentifier(message.senderId)}\u2069',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              Text(
                '${l10n.reportSequence}: $sequence',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              Text(
                reportDateTime(context, message.createdAt),
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Directionality(
            textDirection: reportTextDirection(body),
            child: SelectableText(body, style: const TextStyle(height: 1.45)),
          ),
        ],
      ),
    );
  }
}

class _ResolvedPanel extends StatelessWidget {
  const _ResolvedPanel({required this.report});

  final ReportRecord report;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final outcome = report.resolutionOutcome;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            outcome == null
                ? l10n.reportReportResolved
                : resolutionOutcomeLabel(l10n, outcome),
            style: TextStyle(
              color: scheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.reportResolvedBody,
            style: TextStyle(color: scheme.onSecondaryContainer),
          ),
          if (report.resolutionNote case final note?) ...[
            const SizedBox(height: 8),
            Text(
              '${l10n.reportModeratorNote}: $note',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResolutionDraft {
  const _ResolutionDraft({required this.outcome, this.note});

  final ResolutionOutcome outcome;
  final String? note;
}

class _ResolveSheet extends StatefulWidget {
  const _ResolveSheet({required this.report});

  final ReportRecord report;

  @override
  State<_ResolveSheet> createState() => _ResolveSheetState();
}

class _ResolveSheetState extends State<_ResolveSheet> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  ResolutionOutcome? _outcome;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  List<(ResolutionOutcome, String, String)> get _options => [
    (
      ResolutionOutcome.dismiss,
      context.l10n.reportDismissAction,
      context.l10n.reportDismissDescription,
    ),
    if (widget.report.messageId != null)
      (
        ResolutionOutcome.removeContent,
        context.l10n.reportRemoveContentAction,
        context.l10n.reportRemoveContentDescription,
      ),
    if (widget.report.targetType == ReportTargetType.user ||
        widget.report.targetType == ReportTargetType.message)
      (
        ResolutionOutcome.ban,
        context.l10n.reportBanAction,
        context.l10n.reportBanDescription,
      ),
  ];

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final outcome = _outcome;
    if (outcome == null) return;
    final note = _noteController.text.trim();
    Navigator.of(
      context,
    ).pop(_ResolutionDraft(outcome: outcome, note: note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      20 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.reportResolveReport,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              context.l10n.reportResolutionFinal,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            for (final option in _options)
              AppActionRow(
                selected: _outcome == option.$1,
                onPressed: () => setState(() => _outcome = option.$1),
                showCheck: false,
                leading: AppIcon(
                  _outcome == option.$1
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                ),
                title: Text(option.$2),
                subtitle: Text(option.$3),
              ),
            const SizedBox(height: 16),
            AppTextFormField(
              controller: _noteController,
              maxLength: 500,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              label: context.l10n.reportResolutionNote,
              placeholder: context.l10n.reportResolutionNoteHint,
              validator: (value) => (value?.length ?? 0) > 500
                  ? context.l10n.reportResolutionNoteTooLong
                  : null,
            ),
            const SizedBox(height: 12),
            shadcn.PrimaryButton(
              onPressed: _outcome == null ? null : _submit,
              child: Text(context.l10n.reportResolveReport),
            ),
            const SizedBox(height: 8),
            shadcn.GhostButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.cancel),
            ),
          ],
        ),
      ),
    ),
  );
}
