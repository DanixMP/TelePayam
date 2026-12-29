import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/core/media/authenticated_media.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/services/domain/service_models.dart';
import 'package:university_messenger/features/services/presentation/service_widgets.dart';
import 'package:university_messenger/features/services/services_providers.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';

class TicketChatScreen extends ConsumerStatefulWidget {
  const TicketChatScreen({required this.requestId, super.key});

  final String requestId;

  @override
  ConsumerState<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends ConsumerState<TicketChatScreen> {
  final _message = TextEditingController();
  final _scroll = ScrollController();
  String? _attachmentId;
  var _sending = false;
  var _lastMessageCount = 0;

  @override
  void dispose() {
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _send() async {
    final body = _message.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref
          .read(servicesApiProvider)
          .sendMessage(
            widget.requestId,
            body: body,
            attachmentId: _attachmentId,
          );
      _message.clear();
      setState(() => _attachmentId = null);
      ref.invalidate(ticketMessagesProvider(widget.requestId));
      await ref.read(ticketMessagesProvider(widget.requestId).future);
      _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(serviceErrorMessage(context.l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _chooseAttachment() async {
    final file = await openFile();
    if (file == null) return;
    setState(() => _sending = true);
    try {
      final media = await ref.read(mediaClientProvider).upload(file);
      if (mounted) setState(() => _attachmentId = media.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(serviceErrorMessage(context.l10n, error))),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    ref.watch(serviceRealtimeSyncProvider);
    final messages = ref.watch(ticketMessagesProvider(widget.requestId));
    final accountId = ref.watch(authControllerProvider).state.account?.id;
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.serviceTicketChat),
        actions: [
          AppIconButton(
            onPressed: () =>
                ref.invalidate(ticketMessagesProvider(widget.requestId)),
            tooltip: l10n.refresh,
            icon: const AppIcon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ChatBackdrop(
                child: messages.when(
                  loading: () =>
                      const ListSkeleton(),
                  error: (error, _) => ServiceErrorState(
                    title: l10n.serviceLoadMessagesError,
                    error: error,
                    onRetry: () => ref.invalidate(
                      ticketMessagesProvider(widget.requestId),
                    ),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return ServiceEmptyState(
                        icon: Icons.forum_outlined,
                        title: l10n.serviceNoMessages,
                        body: l10n.serviceNoMessagesBody,
                      );
                    }
                    if (_lastMessageCount != items.length) {
                      _lastMessageCount = items.length;
                      _scrollToBottom();
                    }
                    return RefreshIndicator(
                      onRefresh: () => ref.refresh(
                        ticketMessagesProvider(widget.requestId).future,
                      ),
                      child: ListView.builder(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          14,
                          18,
                          14,
                          18,
                        ),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final previous = index == 0 ? null : items[index - 1];
                          final showDate =
                              previous == null ||
                              !DateUtils.isSameDay(
                                previous.createdAt,
                                item.createdAt,
                              );
                          return Column(
                            children: [
                              if (showDate)
                                _DateLabel(date: item.createdAt.toLocal()),
                              _TicketBubble(
                                message: item,
                                mine: item.senderId == accountId,
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ),
            if (_attachmentId != null)
              ColoredBox(
                color: Theme.of(context).colorScheme.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: AppItemRow(
                    leading: const AppIcon(Icons.attach_file_rounded),
                    title: Text(l10n.attachment),
                    subtitle: Text(
                      _attachmentId!,
                      textDirection: TextDirection.ltr,
                    ),
                    trailing: AppIconButton(
                      onPressed: () => setState(() => _attachmentId = null),
                      tooltip: l10n.serviceRemoveAttachment,
                      icon: const AppIcon(Icons.close_rounded),
                    ),
                  ),
                ),
              ),
            _TicketComposer(
              controller: _message,
              sending: _sending,
              onAttach: _chooseAttachment,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _DateLabel extends StatelessWidget {
  const _DateLabel({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      context.l10n.jalaliDate(date),
      style: Theme.of(context).textTheme.labelMedium
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _TicketBubble extends StatelessWidget {
  const _TicketBubble({required this.message, required this.mine});

  final TicketMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: math.min(560, MediaQuery.sizeOf(context).width * 0.76),
        ),
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsetsDirectional.fromSTEB(13, 10, 10, 7),
        decoration: BoxDecoration(
          color: ChatBackdrop.bubbleColor(context, mine: mine),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.bubble),
            topRight: const Radius.circular(AppRadius.bubble),
            bottomLeft: Radius.circular(
              mine ? AppRadius.bubble : AppRadius.bubbleTail,
            ),
            bottomRight: Radius.circular(
              mine ? AppRadius.bubbleTail : AppRadius.bubble,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Directionality(
              textDirection: _textDirection(message.body),
              child: Text(
                message.body,
                style: TextStyle(
                  color: ChatBackdrop.bubbleForeground(context, mine: mine),
                ),
              ),
            ),
            if (message.attachmentId != null) ...[
              const SizedBox(height: 8),
              AuthenticatedMediaTile(
                mediaId: message.attachmentId!,
                compact: true,
              ),
            ],
            const SizedBox(height: 4),
            Text(
              MaterialLocalizations.of(context).formatTimeOfDay(
                TimeOfDay.fromDateTime(message.createdAt.toLocal()),
                alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                  context,
                ),
              ),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketComposer extends StatelessWidget {
  const _TicketComposer({
    required this.controller,
    required this.sending,
    required this.onAttach,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onAttach;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 6,
          children: [
            AppIconButton(
              onPressed: sending ? null : onAttach,
              tooltip: context.l10n.serviceAddAttachment,
              icon: const AppIcon(Icons.attach_file_rounded),
            ),
            Expanded(
              child: Semantics(
                label: context.l10n.messageHint,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: shadcn.TextField(
                    controller: controller,
                    enabled: !sending,
                    minLines: 1,
                    maxLines: 6,
                    maxLength: 10000,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.newline,
                    placeholder: ExcludeSemantics(
                      child: Text(context.l10n.messageHint),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    onSubmitted: (_) => onSend(),
                  ),
                ),
              ),
            ),
            AppIconButton(
              style: const shadcn.ButtonStyle.primary(
                density: shadcn.ButtonDensity.icon,
              ),
              onPressed: sending ? null : onSend,
              tooltip: context.l10n.send,
              icon: sending
                  ? const SizedBox.square(
                      dimension: 20,
                      child: shadcn.CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Transform.flip(
                      flipX: Directionality.of(context) == TextDirection.rtl,
                      child: const AppIcon(
                        shadcn.LucideIcons.sendHorizontal,
                        size: AppIconSize.lg,
                      ),
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

TextDirection _textDirection(String value) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(value)
    ? TextDirection.rtl
    : TextDirection.ltr;
