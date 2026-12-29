import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/utils/validators.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/communities/domain/community_models.dart';
import 'package:university_messenger/features/communities/presentation/community_widgets.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

import 'package:university_messenger/app/theme/app_metrics.dart';

class CommunityInvitesScreen extends ConsumerStatefulWidget {
  const CommunityInvitesScreen({required this.conversationId, super.key});

  final String conversationId;

  @override
  ConsumerState<CommunityInvitesScreen> createState() =>
      _CommunityInvitesScreenState();
}

class _CommunityInvitesScreenState
    extends ConsumerState<CommunityInvitesScreen> {
  List<CommunityInvite>? _invites;
  Object? _error;
  var _loading = true;
  var _creating = false;
  final Set<String> _revoking = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final invites = await ref
          .read(communityApiProvider)
          .listInvites(widget.conversationId);
      if (mounted) setState(() => _invites = invites);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final options = await showDialog<_InviteOptions>(
      context: context,
      builder: (_) => const _CreateInviteDialog(),
    );
    if (options == null || !mounted) return;
    setState(() => _creating = true);
    try {
      final invite = await ref
          .read(communityApiProvider)
          .createInvite(
            conversationId: widget.conversationId,
            expiresInHours: options.expiresInHours,
            maxUses: options.maxUses,
          );
      if (!mounted) return;
      await _showToken(invite.token!);
      await _load();
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _showToken(String token) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AppDialog(
        title: Text(context.l10n.communityInviteCreated),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(context.l10n.communityCopyInviteHelp),
            const SizedBox(height: 16),
            SelectableText(
              token,
              style: Theme.of(context).textTheme.bodyLarge,
              textDirection: TextDirection.ltr,
            ),
          ],
        ),
        actions: [
          shadcn.GhostButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: token));
              if (context.mounted) {
                showCommunityMessage(
                  context,
                  context.l10n.communityInviteCopied,
                );
              }
            },
            leading: const AppIcon(Icons.copy_rounded),
            child: Text(context.l10n.copy),
          ),
          shadcn.PrimaryButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.done),
          ),
        ],
      ),
    );
  }

  Future<void> _revoke(CommunityInvite invite) async {
    final l10n = context.l10n;
    final confirmed = await confirmCommunityAction(
      context,
      title: l10n.communityRevokeInviteTitle,
      body: l10n.communityRevokeInviteBody,
      confirmLabel: l10n.communityRevokeInvite,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _revoking.add(invite.id));
    try {
      await ref
          .read(communityApiProvider)
          .revokeInvite(
            conversationId: widget.conversationId,
            inviteId: invite.id,
          );
      if (!mounted) return;
      showCommunityMessage(context, context.l10n.communityInviteRevoked);
      await _load();
    } catch (error) {
      if (mounted) {
        showCommunityMessage(context, communityErrorText(context, error));
      }
    } finally {
      if (mounted) setState(() => _revoking.remove(invite.id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: IslandAppBar(
      title: Text(context.l10n.communityInviteLinks),
      actions: [
        AppIconButton(
          tooltip: context.l10n.communityCreateInvite,
          onPressed: _creating ? null : _create,
          icon: const AppIcon(Icons.add_link_rounded),
        ),
      ],
      bottom: _loading
          ? const PreferredSize(
              preferredSize: Size.fromHeight(2),
              child: shadcn.LinearProgressIndicator(minHeight: 2),
            )
          : null,
    ),
    body: CommunityContent(child: _buildBody()),
    floatingActionButton: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: shadcn.PrimaryButton(
        onPressed: _creating ? null : _create,
        leading: _creating
            ? const SizedBox.square(
                dimension: 18,
                child: shadcn.CircularProgressIndicator(strokeWidth: 2),
              )
            : const AppIcon(Icons.add_link_rounded, size: AppIconSize.md),
        child: Text(context.l10n.communityCreateInvite),
      ),
    ),
  );

  Widget _buildBody() {
    final l10n = context.l10n;
    if (_loading && _invites == null) {
      return const ListSkeleton();
    }
    if (_error != null && _invites == null) {
      return CommunityStateMessage(
        icon: Icons.cloud_off_rounded,
        title: l10n.communityLoadInvitesError,
        body: communityErrorText(context, _error),
        actionLabel: l10n.tryAgain,
        onAction: _load,
      );
    }
    final invites = _invites ?? const <CommunityInvite>[];
    if (invites.isEmpty) {
      return CommunityStateMessage(
        icon: Icons.link_off_rounded,
        title: l10n.communityNoInvites,
        body: l10n.communityNoInvitesBody,
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 96),
        itemCount: invites.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final invite = invites[index];
          final active =
              !invite.isRevoked && !invite.isExpired && !invite.isExhausted;
          final revoking = _revoking.contains(invite.id);
          return shadcn.Card(
            padding: const EdgeInsets.all(12),
            child: AppItemRow(
              leading: CircleAvatar(
                child: AppIcon(
                  active ? Icons.link_rounded : Icons.link_off_rounded,
                ),
              ),
              title: Text(_inviteStatus(context, invite)),
              subtitle: Text(_inviteDetails(context, invite)),
              trailing: active
                  ? revoking
                        ? const SizedBox.square(
                            dimension: 22,
                            child: shadcn.CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : AppIconButton(
                            tooltip: l10n.communityRevokeInvite,
                            onPressed: () => _revoke(invite),
                            icon: const AppIcon(Icons.link_off_rounded),
                          )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

class _InviteOptions {
  const _InviteOptions({required this.expiresInHours, required this.maxUses});

  final int? expiresInHours;
  final int? maxUses;
}

enum _InviteExpiry {
  day(24),
  week(168),
  month(720),
  never(null);

  const _InviteExpiry(this.hours);

  final int? hours;
}

class _CreateInviteDialog extends StatefulWidget {
  const _CreateInviteDialog();

  @override
  State<_CreateInviteDialog> createState() => _CreateInviteDialogState();
}

class _CreateInviteDialogState extends State<_CreateInviteDialog> {
  final _usesController = TextEditingController();
  _InviteExpiry _expiry = _InviteExpiry.week;
  bool _usesInvalid = false;

  @override
  void dispose() {
    _usesController.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _usesController.text.trim();
    final uses = text.isEmpty ? null : int.tryParse(asciiDigits(text));
    if (uses != null && (uses < 1 || uses > 10000) ||
        text.isNotEmpty && uses == null) {
      setState(() => _usesInvalid = true);
      return;
    }
    Navigator.pop(
      context,
      _InviteOptions(expiresInHours: _expiry.hours, maxUses: uses),
    );
  }

  @override
  Widget build(BuildContext context) => AppDialog(
    title: Text(context.l10n.communityCreateInvite),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        AppSelect<_InviteExpiry>(
          label: context.l10n.communityExpiresAfter,
          value: _expiry,
          options: _InviteExpiry.values,
          optionLabel: (option) => switch (option) {
            _InviteExpiry.day => context.l10n.communityExpiryOneDay,
            _InviteExpiry.week => context.l10n.communityExpiryOneWeek,
            _InviteExpiry.month => context.l10n.communityExpiryThirtyDays,
            _InviteExpiry.never => context.l10n.communityNeverExpires,
          },
          onChanged: (value) {
            if (value != null) setState(() => _expiry = value);
          },
        ),
        AppTextFormField(
          label: context.l10n.communityMaxUses,
          controller: _usesController,
          keyboardType: TextInputType.number,
          textDirection: TextDirection.ltr,
          errorText: _usesInvalid ? context.l10n.communityMaxUsesInvalid : null,
          onChanged: (_) {
            if (_usesInvalid) setState(() => _usesInvalid = false);
          },
        ),
      ],
    ),
    actions: [
      shadcn.GhostButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.l10n.cancel),
      ),
      shadcn.PrimaryButton(
        onPressed: _submit,
        child: Text(context.l10n.create),
      ),
    ],
  );
}

String _inviteStatus(BuildContext context, CommunityInvite invite) {
  final l10n = context.l10n;
  if (invite.isRevoked) return l10n.communityRevokedInvite;
  if (invite.isExpired) return l10n.communityExpiredInvite;
  if (invite.isExhausted) return l10n.communityUsedInvite;
  return l10n.communityActiveInvite;
}

String _inviteDetails(BuildContext context, CommunityInvite invite) {
  final l10n = context.l10n;
  final maxUses = invite.maxUses;
  final expiresAt = invite.expiresAt;
  final uses = maxUses == null
      ? l10n.communityInviteUses(invite.uses)
      : l10n.communityInviteUsesOf(invite.uses, maxUses);
  final expiry = expiresAt == null
      ? l10n.communityNeverExpires
      : l10n.communityInviteExpires(l10n.jalaliDate(expiresAt.toLocal()));
  return '$uses\n$expiry';
}
