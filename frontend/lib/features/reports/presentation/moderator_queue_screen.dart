import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/reports/data/reports_api.dart';
import 'package:university_messenger/features/reports/domain/report_models.dart';
import 'package:university_messenger/features/reports/presentation/moderator_report_screen.dart';
import 'package:university_messenger/features/reports/presentation/report_ui.dart';
import 'package:university_messenger/features/reports/report_strings.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

typedef OpenModeratorReport = Future<void> Function(ReportRecord report);

class ModeratorQueueScreen extends ConsumerStatefulWidget {
  const ModeratorQueueScreen({this.onOpenReport, super.key});

  static const path = '/home/moderation';

  final OpenModeratorReport? onOpenReport;

  @override
  ConsumerState<ModeratorQueueScreen> createState() =>
      _ModeratorQueueScreenState();
}

class _ModeratorQueueScreenState extends ConsumerState<ModeratorQueueScreen> {
  List<ReportRecord>? _reports;
  Object? _error;
  bool _loading = false;
  bool _requested = false;

  Future<void> _load() async {
    final account = ref.read(authControllerProvider).state.account;
    if (account?.role != UserRole.moderator) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final reports = await ReportsApi(ref.read(apiClientProvider))
          .listModerationQueue();
      if (!mounted) return;
      setState(() {
        _reports = reports;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _openReport(ReportRecord report) async {
    if (widget.onOpenReport case final callback?) {
      await callback(report);
    } else {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => ModeratorReportScreen(initialReport: report),
        ),
      );
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final account = ref.watch(authControllerProvider).state.account;
    final isModerator = account?.role == UserRole.moderator;
    if (isModerator && !_requested) {
      _requested = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.reportModerationTitle),
        actions: [
          if (isModerator)
            AppIconButton(
              onPressed: _loading ? null : _load,
              tooltip: l10n.refresh,
              icon: const AppIcon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: SafeArea(
        child: isModerator
            ? _buildQueue(context)
            : ReportEmptyState(
                icon: Icons.lock_outline_rounded,
                title: l10n.reportModerationAccessTitle,
                body: l10n.reportModerationAccessBody,
              ),
      ),
    );
  }

  Widget _buildQueue(BuildContext context) {
    final l10n = context.l10n;
    if ((_loading || !_requested) && _reports == null) {
      return Center(
        child: Semantics(
          label: l10n.reportLoadingQueue,
          child: const shadcn.CircularProgressIndicator(),
        ),
      );
    }
    if (_error != null && _reports == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ReportErrorPanel(
              message: reportErrorText(l10n, _error!),
              onRetry: _load,
            ),
          ),
        ),
      );
    }
    final reports = _reports ?? const <ReportRecord>[];
    if (reports.isEmpty) {
      return ReportEmptyState(
        icon: Icons.task_alt_rounded,
        title: l10n.reportNoQueueTitle,
        body: l10n.reportNoQueueBody,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: reports.length + (_error == null ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (_error != null && index == 0) {
            return ReportErrorPanel(
              message: reportErrorText(l10n, _error!),
              onRetry: _load,
            );
          }
          final reportIndex = index - (_error == null ? 0 : 1);
          final report = reports[reportIndex];
          return _QueueReportTile(
            report: report,
            currentAccountId: ref
                .read(authControllerProvider)
                .state
                .account!
                .id,
            onTap: () => _openReport(report),
          );
        },
      ),
    );
  }
}

class _QueueReportTile extends StatelessWidget {
  const _QueueReportTile({
    required this.report,
    required this.currentAccountId,
    required this.onTap,
  });

  final ReportRecord report;
  final String currentAccountId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final mine = report.assignedTo == currentAccountId;
    return shadcn.Card(
      padding: const EdgeInsets.all(4),
      child: Tooltip(
        message: l10n.reportOpenReport,
        child: AppActionRow(
          onPressed: onTap,
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 8, 16),
          leading: AppIcon(
            mine ? Icons.assignment_ind_rounded : Icons.outlined_flag_rounded,
            color: scheme.primary,
          ),
          title: Text(
            reportReasonLabel(l10n, report.reason),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                '${reportTargetLabel(l10n, report.targetType)} · ${mine ? l10n.reportAssignedToYou : l10n.unassigned}',
              ),
              Text(reportDateTime(context, report.createdAt)),
            ],
          ),
          trailing: const AppIcon(Icons.navigate_next_rounded),
        ),
      ),
    );
  }
}
