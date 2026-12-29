import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/app/theme/app_tokens.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/media/audio_player_ui.dart';
import 'package:university_messenger/core/media/authenticated_media.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/media/message_attachments.dart';
import 'package:university_messenger/core/media/voice_recorder.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_dialog.dart';
import 'package:university_messenger/core/widgets/app_form_fields.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/chat_backdrop.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';
import 'package:university_messenger/features/calls/calls_feature.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/data/upload_queue.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/chats/presentation/chat_activity.dart';
import 'package:university_messenger/features/chats/presentation/drag_select.dart';
import 'package:university_messenger/features/chats/presentation/chat_media_picker.dart';
import 'package:university_messenger/features/chats/presentation/message_actions_menu.dart';
import 'package:university_messenger/features/chats/presentation/message_receipts.dart';
import 'package:university_messenger/features/chats/presentation/send_transition.dart';
import 'package:university_messenger/features/chats/presentation/upload_bubble.dart';
import 'package:university_messenger/features/chats/presentation/voice_record_bar.dart';
import 'package:university_messenger/features/communities/data/community_api.dart';
import 'package:university_messenger/features/people/profile_screen.dart';
import 'package:university_messenger/features/reports/reports.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({
    required this.conversationId,
    this.embedded = false,
    this.initialMessageId,
    super.key,
  });

  final String conversationId;
  final bool embedded;

  /// A message to scroll to once the history is shown, e.g. when opened from
  /// the shared media gallery of a profile.
  final String? initialMessageId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen>
    with SingleTickerProviderStateMixin {
  final _messageController = TextEditingController();
  final _messageFocusNode = FocusNode();
  final _selectionFocusNode = FocusNode(skipTraversal: true);
  final _scrollController = ScrollController();
  Timer? _typingTimer;
  var _typingSent = false;
  var _typingSentAt = DateTime(0);
  var _didInitialScroll = false;
  String? _pendingMessageId;
  String? _lastVisibleMessageId;
  int _lastMarkedRead = 0;
  var _historyLoading = false;
  var _historyRun = 0;
  var _historyError = false;
  ChatMessage? _replyingTo;
  ChatMessage? _editing;
  final _selectedMessageIds = <String>{};
  final _changingReactions = <String>{};
  bool _selectionBusy = false;
  final Map<String, GlobalKey> _messageKeys = {};
  final Map<String, GlobalKey> _bubbleKeys = {};
  Map<String, String> _memberNames = const {};
  Map<String, String?> _memberAvatars = const {};
  String? _memberNamesFor;
  var _memberNamesLoaded = false;
  var _memberNamesRun = 0;
  final Set<String> _memberNameMisses = {};
  var _panelOpen = false;
  var _panelTab = 0;
  final _composerKey = GlobalKey();
  final _composerFieldKey = GlobalKey();
  final _sendButtonKey = GlobalKey();
  final _historyKey = GlobalKey();
  late final _sendAnimationController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  OverlayEntry? _sendAnimationEntry;
  bool _sendAnimationPending = false;
  String? _sendAnimationClientId;
  Set<String> _alreadySending = const {};
  String? _sendAnimationTargetId;
  SendAnimationStyle _sendAnimationStartStyle = SendAnimationStyle.off;
  double _sendAnimationStartSpeed = 1;
  Rect? _sendAnimationStartButtonRect;
  Rect? _sendAnimationStartFieldRect;
  Rect? _sendAnimationStartComposerRect;
  ChatMessage? _sendAnimationMessage;
  ChatMessage? _sendAnimationReply;
  bool _sendAnimationShowReply = false;
  bool _sendAnimationColorBySender = false;
  String? _sendAnimationSenderName;
  String? _sendAnimationReplyName;
  int _sendAnimationPeerReadSequence = 0;
  int _sendAnimationRun = 0;

  @override
  void initState() {
    super.initState();
    _pendingMessageId = widget.initialMessageId;
    _messageFocusNode.addListener(_onComposerFocus);
    _focusComposerOnWeb();
    _sendAnimationController.addStatusListener(_onSendAnimationStatus);
    unawaited(_loadRecent());
  }

  bool get _touchInput => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => true,
    _ => false,
  };

  /// On touch devices the emoji panel and the keyboard take turns, like in
  /// Telegram: focusing the field closes the panel.
  void _onComposerFocus() {
    if (_panelOpen && _touchInput && _messageFocusNode.hasFocus) {
      setState(() => _panelOpen = false);
    }
  }

  void _togglePanel() {
    if (_panelOpen) {
      setState(() => _panelOpen = false);
      _messageFocusNode.requestFocus();
    } else {
      setState(() => _panelOpen = true);
      if (_touchInput) _messageFocusNode.unfocus();
    }
  }

  void _backspace() {
    final value = _messageController.value;
    final selection = value.selection.isValid
        ? value.selection
        : TextSelection.collapsed(offset: value.text.length);
    final int from;
    final int to = selection.end;
    if (!selection.isCollapsed) {
      from = selection.start;
    } else if (selection.start > 0) {
      from = value.text
          .substring(0, selection.start)
          .characters
          .skipLast(1)
          .toString()
          .length;
    } else {
      return;
    }
    final body = value.text.replaceRange(from, to, '');
    _messageController.value = TextEditingValue(
      text: body,
      selection: TextSelection.collapsed(offset: from),
    );
    _onChanged(body);
  }

  void _focusComposerOnWeb() {
    if (!kIsWeb) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _messageFocusNode.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant ChatScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationId == widget.conversationId) {
      final target = widget.initialMessageId;
      if (target != null && target != oldWidget.initialMessageId) {
        if (_didInitialScroll) {
          unawaited(_jumpToMessage(target));
        } else {
          _pendingMessageId = target;
        }
      }
      return;
    }
    _didInitialScroll = false;
    _pendingMessageId = widget.initialMessageId;
    _lastVisibleMessageId = null;
    _lastMarkedRead = 0;
    _historyError = false;
    _replyingTo = null;
    _editing = null;
    _selectedMessageIds.clear();
    _selectionBusy = false;
    _memberNames = const {};
    _memberAvatars = const {};
    _memberNamesFor = null;
    _memberNamesLoaded = false;
    _memberNamesRun++;
    _memberNameMisses.clear();
    _messageKeys.clear();
    _bubbleKeys.clear();
    _sendAnimationRun++;
    _sendAnimationController.stop();
    _sendAnimationEntry?.remove();
    _sendAnimationEntry = null;
    _sendAnimationPending = false;
    _sendAnimationClientId = null;
    _sendAnimationTargetId = null;
    _sendAnimationMessage = null;
    _sendAnimationReply = null;
    _sendAnimationStartButtonRect = null;
    _sendAnimationStartFieldRect = null;
    _sendAnimationStartComposerRect = null;
    _messageController.clear();
    _panelOpen = false;
    _focusComposerOnWeb();
    unawaited(_loadRecent());
  }

  Future<void> _loadMemberNames() async {
    final run = ++_memberNamesRun;
    try {
      final members = await ref
          .read(communityApiProvider)
          .listMembers(widget.conversationId);
      if (!mounted || run != _memberNamesRun) return;
      setState(() {
        _memberNames = {
          for (final member in members) member.user.id: member.user.displayName,
        };
        _memberAvatars = {
          for (final member in members) member.user.id: member.user.avatarId,
        };
        _memberNamesLoaded = true;
      });
    } catch (_) {
      if (mounted && run == _memberNamesRun) _memberNamesLoaded = true;
    }
  }

  Future<void> _loadRecent() async {
    final run = ++_historyRun;
    setState(() {
      _historyLoading = true;
      _historyError = false;
    });
    try {
      await ref
          .read(chatRepositoryProvider)
          .loadRecentMessages(widget.conversationId);
    } catch (_) {
      if (mounted && run == _historyRun) setState(() => _historyError = true);
    } finally {
      if (mounted && run == _historyRun) {
        setState(() => _historyLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    if (_typingSent) {
      ref.read(chatRepositoryProvider).setTyping(widget.conversationId, false);
    }
    _messageController.dispose();
    _messageFocusNode.removeListener(_onComposerFocus);
    _messageFocusNode.dispose();
    _selectionFocusNode.dispose();
    _scrollController.dispose();
    _sendAnimationRun++;
    _sendAnimationController
      ..removeStatusListener(_onSendAnimationStatus)
      ..dispose();
    _sendAnimationEntry?.remove();
    _sendAnimationEntry = null;
    super.dispose();
  }

  void _onChanged(String value) {
    final repository = ref.read(chatRepositoryProvider);
    _typingTimer?.cancel();
    if (value.trim().isEmpty) {
      if (_typingSent) repository.setTyping(widget.conversationId, false);
      _typingSent = false;
      return;
    }
    // Repeat while the person keeps writing: receivers expire it after 6s.
    final now = DateTime.now();
    if (!_typingSent ||
        now.difference(_typingSentAt) >= const Duration(seconds: 4)) {
      _typingSent = true;
      _typingSentAt = now;
      repository.setTyping(widget.conversationId, true);
    }
    _typingTimer = Timer(const Duration(seconds: 3), () {
      if (_typingSent) {
        _typingSent = false;
        repository.setTyping(widget.conversationId, false);
      }
    });
  }

  void _onSendAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) _finishSendAnimation();
  }

  Rect? _overlayRect(GlobalKey key, RenderBox? overlayBox) {
    if (overlayBox == null) return null;
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size;
  }

  /// Experimental: the sent message stays hidden until a copy of its real
  /// bubble flies from the composer and lands exactly on it.
  void _animateMessageSent(String text) {
    final settings = ref.read(settingsControllerProvider);
    if (!settings.sendAnimation) return;
    if (text.trim().isEmpty || MediaQuery.disableAnimationsOf(context)) return;
    final overlay = Overlay.maybeOf(context);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    final run = ++_sendAnimationRun;
    _sendAnimationController.stop();
    _sendAnimationEntry?.remove();
    _sendAnimationEntry = null;
    _sendAnimationPending = true;
    // A prior message may still be sending when the composer rebuilds.
    _alreadySending = {
      for (final item
          in ref.read(messagesProvider(widget.conversationId)).valueOrNull ??
              const <ChatMessage>[])
        if (item.delivery == MessageDelivery.sending &&
            item.clientMessageId != null)
          item.clientMessageId!,
    };
    _sendAnimationClientId = null;
    _sendAnimationTargetId = null;
    _sendAnimationStartStyle = settings.sendAnimationStyle;
    _sendAnimationStartSpeed = settings.sendAnimationSpeed;
    _sendAnimationStartButtonRect = _overlayRect(_sendButtonKey, overlayBox);
    _sendAnimationStartFieldRect = _overlayRect(_composerFieldKey, overlayBox);
    _sendAnimationStartComposerRect = _overlayRect(_composerKey, overlayBox);
    _sendAnimationMessage = null;
    _sendAnimationReply = null;
    _sendAnimationShowReply = false;
    _sendAnimationColorBySender = false;
    _sendAnimationSenderName = null;
    _sendAnimationReplyName = null;
    _sendAnimationPeerReadSequence = 0;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _flySendAnimation(0, run),
    );
  }

  void _flySendAnimation(int attempt, int run) {
    if (!mounted || !_sendAnimationPending || run != _sendAnimationRun) return;
    final style = _sendAnimationStartStyle;
    final overlay = Overlay.maybeOf(context);
    final overlayBox = overlay?.context.findRenderObject() as RenderBox?;
    final historyBox =
        _historyKey.currentContext?.findRenderObject() as RenderBox?;
    final targetId = _sendAnimationTargetId;
    // Reserve space before measuring. A concurrent animated scroll would
    // otherwise move the real bubble away from the overlay's destination.
    if (targetId != null &&
        attempt < 24 &&
        _scrollController.hasClients &&
        _scrollController.position.extentAfter > 0.5) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _flySendAnimation(attempt + 1, run),
      );
      return;
    }
    final message = _sendAnimationMessage;
    final bubbleBox = targetId == null
        ? null
        : _bubbleKeys[targetId]?.currentContext?.findRenderObject()
              as RenderBox?;
    if ((targetId == null ||
            message == null ||
            bubbleBox == null ||
            !bubbleBox.hasSize) &&
        attempt < 24) {
      // The optimistic message may need a few frames to be stored, streamed
      // and laid out before its final bubble position is known.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _flySendAnimation(attempt + 1, run),
      );
      WidgetsBinding.instance.scheduleFrame();
      return;
    }
    if (overlay == null ||
        overlayBox == null ||
        targetId == null ||
        message == null ||
        bubbleBox == null ||
        !bubbleBox.hasSize) {
      _finishSendAnimation(run);
      return;
    }
    final end =
        bubbleBox.localToGlobal(Offset.zero, ancestor: overlayBox) &
        bubbleBox.size;
    if (end.isEmpty || end.width < 1 || end.height < 1) {
      _finishSendAnimation(run);
      return;
    }
    final historyRect =
        historyBox != null && historyBox.attached && historyBox.hasSize
        ? historyBox.localToGlobal(Offset.zero, ancestor: overlayBox) &
              historyBox.size
        : Rect.fromLTWH(0, 0, overlayBox.size.width, overlayBox.size.height);
    if (historyRect.isEmpty) {
      _finishSendAnimation(run);
      return;
    }

    final rtl = Directionality.of(context) == TextDirection.rtl;
    final composerRect = _sendAnimationStartComposerRect;
    final fieldRect =
        _sendAnimationStartFieldRect ??
        (composerRect == null
            ? null
            : Rect.fromLTWH(
                composerRect.left + 8,
                composerRect.bottom - 56,
                composerRect.width - 16,
                48,
              )) ??
        Rect.fromLTWH(end.left, end.bottom, end.width, 48);
    final buttonRect =
        _sendAnimationStartButtonRect ??
        (composerRect == null
            ? Rect.fromLTWH(
                rtl ? end.left : end.right - 48,
                end.bottom + 64,
                48,
                48,
              )
            : Rect.fromLTWH(
                rtl ? composerRect.left + 8 : composerRect.right - 56,
                composerRect.bottom - 56,
                48,
                48,
              ));

    final controller = _sendAnimationController;
    final surface = _MessageBubbleSurface(
      message: message,
      peerReadSequence: _sendAnimationPeerReadSequence,
      reply: _sendAnimationReply,
      showReply: _sendAnimationShowReply,
      senderName: _sendAnimationSenderName,
      replyName: _sendAnimationReplyName,
      colorBySender: _sendAnimationColorBySender,
      mine: true,
    );

    controller.stop();
    _sendAnimationEntry?.remove();
    // Clip to this conversation, even when the chat is embedded in a split view.
    final pane =
        style == SendAnimationStyle.fromBar ||
            style == SendAnimationStyle.fromButton
        ? historyRect.expandToInclude(
            composerRect ?? fieldRect.expandToInclude(buttonRect),
          )
        : historyRect;
    final origin = pane.topLeft;
    final fieldColor = _composerColors(context).$2;
    final entry = OverlayEntry(
      builder: (context) => Positioned.fromRect(
        rect: pane,
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: ClipRect(
              child: Stack(
                children: [
                  SendTransition(
                    style: style,
                    animation: controller,
                    target: end.shift(-origin),
                    field: fieldRect.shift(-origin),
                    fieldColor: fieldColor,
                    button: buttonRect.shift(-origin),
                    rightEdge: historyRect.right - origin.dx,
                    child: surface,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    _sendAnimationEntry = entry;
    overlay.insert(entry);
    controller.duration = SendTransition.duration(
      style,
      _sendAnimationStartSpeed,
    );
    controller.forward(from: 0);
  }

  void _finishSendAnimation([int? run]) {
    if (run != null && run != _sendAnimationRun) return;
    _sendAnimationEntry?.remove();
    _sendAnimationEntry = null;
    _sendAnimationMessage = null;
    _sendAnimationReply = null;
    _sendAnimationStartButtonRect = null;
    _sendAnimationStartFieldRect = null;
    _sendAnimationStartComposerRect = null;
    if (!mounted) {
      _sendAnimationPending = false;
      _sendAnimationClientId = null;
      _sendAnimationTargetId = null;
      return;
    }
    setState(() {
      _sendAnimationPending = false;
      _sendAnimationClientId = null;
      _sendAnimationTargetId = null;
    });
  }

  /// Music, files, photos, videos, GIFs and voice notes carry a caption.
  /// Stickers do not, and a forwarded caption stays as its author wrote it.
  bool _canCaption(ChatMessage message) =>
      message.attachmentIds.isNotEmpty &&
      message.type != 'sticker' &&
      message.forwardFrom == null;

  String _captionActionLabel(String? caption) {
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    if (caption == null || caption.isEmpty) {
      return fa ? 'افزودن کپشن' : 'Add caption';
    }
    return fa ? 'ویرایش کپشن' : 'Edit caption';
  }

  Future<void> _send() async {
    final body = _messageController.text;
    final editing = _editing;
    // An edited media message may be left without a caption; text may not.
    if (body.trim().isEmpty && (editing?.attachmentIds.isEmpty ?? true)) return;
    final replyingTo = _replyingTo;
    _typingTimer?.cancel();
    _typingSent = false;
    ref.read(chatRepositoryProvider).setTyping(widget.conversationId, false);
    final chat = widget.conversationId;
    if (editing == null) {
      // Capture the send-button / composer geometry before the field clears
      // and the send button slides away.
      _animateMessageSent(body);
      _messageController.clear();
    }
    await _runChatAction(() async {
      final repository = ref.read(chatRepositoryProvider);
      if (editing != null) {
        await repository.editMessage(editing.id, body);
      } else {
        await repository.sendMessage(
          chat,
          body: body,
          replyToId: replyingTo?.id,
        );
      }
      if (!mounted || chat != widget.conversationId) return;
      if (editing != null && _messageController.text == body) {
        _messageController.clear();
      }
      setState(() {
        if (_editing == editing) _editing = null;
        if (_replyingTo == replyingTo) _replyingTo = null;
      });
      _scrollToBottom();
    });
  }

  void _pauseAudioForRecording() {
    final audio = ref.read(audioPlayerProvider);
    if (audio.player?.value.isPlaying ?? false) unawaited(audio.toggle());
  }

  Future<void> _openMediaPicker() async {
    final chat = widget.conversationId;
    final selection = await showChatMediaPicker(
      context,
      caption: _messageController.text,
    );
    if (!mounted || widget.conversationId != chat || _editing != null) return;
    await _handlePick(chat, selection);
  }

  /// Picks from the inline emoji / GIF / sticker panel.
  Future<void> _onPanelPick(ChatPick pick) async {
    if (_editing != null && pick is! PickedEmoji) return;
    await _handlePick(widget.conversationId, pick);
  }

  Future<void> _handlePick(String chat, ChatPick? selection) async {
    switch (selection) {
      case PickedFiles(:final files, caption: final typed):
        await _sendAttachments(files, typed);
      case PickedPoll():
        await _createPoll();
      case PickedEmoji(:final emoji):
        final value = _messageController.value;
        final range = value.selection.isValid
            ? value.selection
            : TextSelection.collapsed(offset: value.text.length);
        final body = value.text.replaceRange(range.start, range.end, emoji);
        _messageController.value = TextEditingValue(
          text: body,
          selection: TextSelection.collapsed(
            offset: range.start + emoji.length,
          ),
        );
        _onChanged(body);
        if (!_panelOpen) _messageFocusNode.requestFocus();
      case PickedMedia(:final mediaId, :final stickerId):
        final repository = ref.read(chatRepositoryProvider);
        final reply = _replyingTo;
        await _runChatAction(() async {
          await repository.sendMessage(
            chat,
            type: stickerId == null ? 'animation' : 'sticker',
            attachmentIds: [mediaId],
            replyToId: reply?.id,
          );
          if (mounted && chat == widget.conversationId) {
            setState(() {
              if (_replyingTo == reply) _replyingTo = null;
            });
            _scrollToBottom();
          }
          if (stickerId != null) {
            await repository.markStickerRecent(stickerId);
          }
        });
      case null:
        break;
    }
  }

  Future<void> _sendAttachments(List<XFile> files, String typedCaption) async {
    if (files.isEmpty) return;
    final chat = widget.conversationId;
    final caption = typedCaption.trim();
    final reply = _replyingTo;
    final client = ref.read(mediaClientProvider);
    final queue = ref.read(uploadQueueProvider);
    var type = 'album';
    final items = <UploadItem>[];
    for (final file in files) {
      final kind = switch (file.name.split('.').last.toLowerCase()) {
        'mp3' || 'm4a' || 'ogg' || 'oga' || 'opus' => 'audio',
        'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' => 'image',
        'mp4' || 'webm' => 'video',
        _ => 'file',
      };
      late final UploadItem item;
      item = UploadItem(
        name: file.name,
        kind: kind,
        length: file.length,
        read: kind == 'image' || kind == 'audio' ? file.readAsBytes : null,
        upload: (onProgress, cancel) async {
          final media = await client.upload(
            file,
            onProgress: onProgress,
            cancelToken: cancel,
          );
          // A single file takes the type the server detected.
          if (files.length == 1) {
            queue.setType(
              item,
              switch (media.kind) {
                'gif' => 'animation',
                'document' => 'file',
                _ => media.kind,
              },
            );
          }
          return media.id;
        },
      );
      items.add(item);
    }
    if (items.length == 1 &&
        (items.single.kind == 'image' || items.single.kind == 'video')) {
      type = items.single.kind;
    } else if (items.length == 1) {
      type = items.single.kind == 'audio' ? 'audio' : 'file';
    }
    queue.add(
      chatId: chat,
      items: items,
      type: type,
      caption: caption,
      replyToId: reply?.id,
    );
    // The caption now belongs to the pending message.
    if (_editing == null) {
      _messageController.clear();
      _typingTimer?.cancel();
      _typingSent = false;
      ref.read(chatRepositoryProvider).setTyping(chat, false);
    }
    setState(() => _replyingTo = null);
    _scrollToBottom();
  }

  void _sendVoice(VoiceRecording clip) {
    final reply = _replyingTo;
    final client = ref.read(mediaClientProvider);
    final seconds = clip.duration.round();
    final title = Localizations.localeOf(context).languageCode == 'fa'
        ? 'پیام صوتی'
        : 'Voice message';
    ref
        .read(uploadQueueProvider)
        .add(
          chatId: widget.conversationId,
          type: 'voice',
          replyToId: reply?.id,
          items: [
            UploadItem(
              name:
                  '$title ${seconds ~/ 60}:'
                  '${(seconds % 60).toString().padLeft(2, '0')}',
              kind: 'voice',
              duration: clip.duration,
              waveform: clip.waveform,
              length: () async => clip.bytes.length,
              upload: (onProgress, cancel) async {
                final media = await client.uploadVoice(
                  bytes: clip.bytes,
                  mime: clip.mime,
                  duration: clip.duration,
                  waveform: clip.waveform,
                  onProgress: onProgress,
                  cancelToken: cancel,
                );
                return media.id;
              },
            ),
          ],
        );
    setState(() => _replyingTo = null);
    _scrollToBottom();
  }

  /// The message as it will look, drawn by the same surface as sent ones.
  Widget _pendingBubble(UploadJob job, List<ChatMessage> history) {
    final reply = history.where((m) => m.id == job.replyToId).firstOrNull;
    return Padding(
      key: ValueKey('upload-${job.id}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.centerRight,
        child: _MessageBubbleSurface(
          message: ChatMessage(
            id: 'upload-${job.id}',
            conversationId: job.chatId,
            senderId: '',
            type: job.type,
            body: job.caption.isEmpty ? null : job.caption,
            replyToId: job.replyToId,
            attachmentIds: ['upload-${job.id}'],
            createdAt: job.createdAt,
            delivery: MessageDelivery.sending,
          ),
          attachments: UploadAttachments(
            job: job,
            onCancel: () => _cancelUpload(job.id),
            onRetry: () => ref.read(uploadQueueProvider).retry(job.id),
          ),
          peerReadSequence: 0,
          reply: reply,
          showReply: job.replyToId != null,
          senderName: null,
          replyName: null,
          colorBySender: false,
          mine: true,
        ),
      ),
    );
  }

  void _cancelUpload(int id) {
    final job = ref.read(uploadQueueProvider).cancel(id);
    // Give a typed caption back instead of losing it.
    if (job != null && _editing == null && _messageController.text.isEmpty) {
      _messageController.text = job.caption;
    }
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _runChatAction(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) {
        _notice(localizedApiError(context.l10n, apiErrorCode(error)));
      }
    }
  }

  Future<void> _createPoll() async {
    final chat = widget.conversationId;
    final form = GlobalKey<FormState>();
    final values = List.filled(3, '');
    final poll = await showDialog<ChatPoll>(
      context: context,
      builder: (context) {
        final l10n = context.l10n;
        return AppDialog(
          title: Text(l10n.chatCreatePoll),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                for (var index = 0; index < values.length; index++)
                  AppTextFormField(
                    autofocus: index == 0,
                    label: index == 0
                        ? l10n.chatPollQuestion
                        : l10n.chatPollOption(index),
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? l10n.requiredField
                        : null,
                    onChanged: (value) => values[index] = value.trim(),
                  ),
              ],
            ),
          ),
          actions: [
            shadcn.GhostButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.cancel),
            ),
            shadcn.PrimaryButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  ChatPoll(
                    question: values.first,
                    options: values.sublist(1),
                    voteCounts: const [0, 0],
                  ),
                );
              },
              child: Text(l10n.create),
            ),
          ],
        );
      },
    );
    if (poll == null || !mounted || chat != widget.conversationId) return;
    await _runChatAction(() async {
      await ref
          .read(chatRepositoryProvider)
          .sendMessage(chat, type: 'poll', poll: poll);
      if (mounted && chat == widget.conversationId) _scrollToBottom();
    });
  }

  Future<void> _forwardMessages(
    List<ChatMessage> messages, {
    ValueChanged<String>? onForwarded,
  }) async {
    final chat = widget.conversationId;
    final repo = ref.read(chatRepositoryProvider);
    try {
      final conversations = await repo.watchConversations().first;
      if (!mounted || widget.conversationId != chat) return;
      final target = await showDialog<String>(
        context: context,
        builder: (context) => AppDialog(
          title: Text(context.l10n.chatForwardTo),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppActionRow(
                leading: const AppIcon(Icons.bookmark_outline),
                title: Text(context.l10n.savedMessages),
                onPressed: () => Navigator.pop(context, 'saved'),
              ),
              for (final item in conversations)
                if (!item.isSavedMessages &&
                    item.id != chat &&
                    (item.type != ConversationType.channel ||
                        ['owner', 'admin'].contains(item.myRole)))
                  AppActionRow(
                    leading: const CircleAvatar(
                      child: AppIcon(Icons.chat_bubble_outline_rounded),
                    ),
                    title: Text(chatTitle(context.l10n, item)),
                    onPressed: () => Navigator.pop(context, item.id),
                  ),
            ],
          ),
        ),
      );
      if (target == null || !mounted || widget.conversationId != chat) return;
      final id = target == 'saved'
          ? await repo.openDm(
              ref.read(authControllerProvider).state.account!.id,
            )
          : target;
      for (final message in messages) {
        await repo.sendMessage(
          id,
          type: message.type,
          body: message.body,
          poll: message.poll,
          attachmentIds: message.attachmentIds,
          forwardFrom: {'message_id': message.id},
        );
        onForwarded?.call(message.id);
      }
      if (mounted && widget.conversationId == chat) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.chatForwardAdded),
            action: SnackBarAction(
              label: context.l10n.open,
              onPressed: () => context.go('/home/chat/$id'),
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted && widget.conversationId == chat) {
        final l10n = context.l10n;
        final code = apiErrorCode(error);
        _notice(
          code == null || code == 'request_failed'
              ? l10n.chatForwardFailed
              : localizedApiError(l10n, code),
        );
      }
    }
  }

  void _showPinnedMessages() {
    final chat = widget.conversationId;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _PinnedMessagesPage(
          conversationId: chat,
          onOpenMessage: (messageId) {
            if (mounted && chat == widget.conversationId) {
              unawaited(_jumpToMessage(messageId));
            }
          },
        ),
      ),
    );
  }

  Future<void> _jumpToMessage(String messageId) async {
    final chat = widget.conversationId;
    final repository = ref.read(chatRepositoryProvider);
    var items =
        ref.read(messagesProvider(chat)).valueOrNull ?? const <ChatMessage>[];

    // Older pinned/replied messages may not be in the currently loaded window.
    for (
      var attempt = 0;
      attempt < 30 && !items.any((item) => item.id == messageId);
      attempt++
    ) {
      if (items.isEmpty) break;
      final previousLength = items.length;
      await repository.loadOlderMessages(chat);
      if (!mounted || chat != widget.conversationId) return;
      await Future<void>.delayed(const Duration(milliseconds: 90));
      items = ref.read(messagesProvider(chat)).valueOrNull ?? items;
      if (items.length <= previousLength) break;
    }

    if (!mounted || chat != widget.conversationId) return;
    final visible = items.where((item) => item.deletedAt == null).toList();
    final targetIndex = visible.indexWhere((item) => item.id == messageId);
    if (targetIndex < 0) {
      _notice(context.l10n.chatOriginalUnavailable);
      return;
    }

    // ListView.builder lazily mounts rows. Estimate first, then refine by the
    // range of message rows currently mounted in the viewport/cache area.
    if (_scrollController.hasClients) {
      final estimatedOffset = (targetIndex + 1) * 112.0;
      await _scrollController.animateTo(
        estimatedOffset
            .clamp(0.0, _scrollController.position.maxScrollExtent)
            .toDouble(),
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );

      for (var attempt = 0; attempt < 12; attempt++) {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted ||
            chat != widget.conversationId ||
            !_scrollController.hasClients) {
          return;
        }
        if (_messageKeys[messageId]?.currentContext != null) break;

        final mountedIndexes = <int>[];
        for (var index = 0; index < visible.length; index++) {
          if (_messageKeys[visible[index].id]?.currentContext != null) {
            mountedIndexes.add(index);
          }
        }
        if (mountedIndexes.isEmpty) break;

        final position = _scrollController.position;
        final step = position.viewportDimension * 0.7;
        final nextOffset = targetIndex < mountedIndexes.first
            ? position.pixels - step
            : position.pixels + step;
        await _scrollController.animateTo(
          nextOffset.clamp(0.0, position.maxScrollExtent).toDouble(),
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
        );
      }
    }
    if (!mounted || chat != widget.conversationId) return;
    final key = _messageKeys[messageId];
    if (key == null || key.currentContext == null) {
      _notice(context.l10n.chatOriginalUnavailable);
      return;
    }
    await Scrollable.ensureVisible(
      key.currentContext!,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOutCubic,
      alignment: 0.42,
    );
  }

  bool _canManage(ChatConversation? chat) => switch (chat?.myRole) {
    'admin' || 'owner' => true,
    _ => false,
  };

  /// Only channel owners and administrators may post; everyone else reads.
  bool _isReadOnlyChannel(ChatConversation? chat) =>
      chat?.type == ConversationType.channel &&
      chat?.myRole != null &&
      !_canManage(chat);

  bool _canReply(ChatConversation? chat) =>
      chat?.type != ConversationType.channel ||
      chat?.myRole == null ||
      _canManage(chat);

  void _beginReply(ChatMessage message) {
    if (_editing != null) _messageController.clear();
    setState(() {
      _editing = null;
      _replyingTo = message;
    });
    _messageFocusNode.requestFocus();
  }

  static const _quickReactions = ['👍', '❤️', '🔥', '😂', '😮', '😢', '👏'];

  Future<void> _showMessageActions(
    ChatMessage message,
    Rect anchor,
    ChatConversation? chat,
  ) async {
    final l10n = context.l10n;
    final repository = ref.read(chatRepositoryProvider);
    final accountId = ref.read(authControllerProvider).state.account?.id;
    final mine = message.isMine(accountId);
    final body = chatMessageBody(l10n, message);
    final canCopy =
        message.type == 'text' && body != null && body.trim().isNotEmpty;
    final pinned =
        ref
            .read(pinnedMessagesProvider(message.conversationId))
            .valueOrNull
            ?.any((item) => item.id == message.id) ??
        false;

    // Private chat: show when the peer saw my message. Group: show who saw it.
    // Reading lists are hidden from other people's messages, channels and very
    // large groups (the server enforces the same rules).
    final receiptsMode = !mine || AppConfig.demoMode
        ? ReceiptsMode.none
        : chat?.type == ConversationType.group &&
              chat!.memberCount <= messageReceiptsGroupLimit
        ? ReceiptsMode.group
        : chat?.type == ConversationType.dm
        ? ReceiptsMode.direct
        : ReceiptsMode.none;
    final showReactions =
        chat?.type != ConversationType.channel && message.reactions.isNotEmpty;
    // Who reacted is for every member, also on other people's messages.
    final receipts =
        AppConfig.demoMode ||
            (receiptsMode == ReceiptsMode.none && !showReactions)
        ? Future<MessageReceipts?>.value()
        : fetchMessageReceipts(ref.read(apiClientProvider).dio, message.id);

    await showMessageActionsMenu(
      context,
      anchor: anchor,
      reactions: _quickReactions,
      reactionLabel: l10n.chatReactWith,
      receiptsMode: receiptsMode,
      receipts: receipts,
      showReactions: showReactions,
      accountId: accountId,
      knownMyReaction: message.myReaction,
      onReact: (emoji) => _toggleReaction(message, emoji),
      actions: [
        if (_canReply(chat))
          MessageMenuAction(
            icon: Icons.reply_rounded,
            label: l10n.chatReply,
            onTap: () => _beginReply(message),
          ),
        for (final id in message.attachmentIds)
          if (ref.read(audioPlayerProvider).known[id] case final audio?
              when !audio.isVoice)
            MessageMenuAction(
              icon: Icons.library_music_outlined,
              label: Localizations.localeOf(context).languageCode == 'fa'
                  ? 'ذخیره در موسیقی'
                  : 'Save to Music',
              onTap: () async {
                try {
                  await ref
                      .read(mediaClientProvider)
                      .save(audio.id, resource: audio);
                } catch (_) {
                  if (mounted) _notice(context.l10n.mediaPlaybackUnavailable);
                }
              },
            ),
        MessageMenuAction(
          icon: Icons.forward_rounded,
          label: l10n.chatForward,
          onTap: () => _forwardMessages([message]),
        ),
        if (canCopy)
          MessageMenuAction(
            icon: Icons.content_copy_rounded,
            label: l10n.copy,
            onTap: () async {
              await Clipboard.setData(ClipboardData(text: body));
              if (mounted) _notice(context.l10n.chatMessageCopied);
            },
          ),
        if (chat?.type == ConversationType.dm ||
            chat?.myRole == null ||
            _canManage(chat))
          MessageMenuAction(
            icon: pinned ? Icons.push_pin : Icons.push_pin_outlined,
            label: pinned ? l10n.chatUnpinMessage : l10n.chatPinMessage,
            onTap: () =>
                _runChatAction(() => repository.setPinned(message.id, !pinned)),
          ),
        if (mine &&
            _canReply(chat) &&
            (message.type == 'text' || _canCaption(message)))
          MessageMenuAction(
            icon: Icons.edit_outlined,
            label: message.type == 'text'
                ? l10n.edit
                : _captionActionLabel(body),
            onTap: () {
              setState(() {
                _editing = message;
                _replyingTo = null;
                _messageController.text = body ?? '';
              });
              _messageFocusNode.requestFocus();
            },
          ),
        if (message.attachmentIds.isNotEmpty)
          ...switch (message.type) {
            'sticker' => [
              MessageMenuAction(
                icon: Icons.star_outline,
                label: l10n.chatFavoriteSticker,
                onTap: () => _saveMessageMedia(message, sticker: true),
              ),
            ],
            'animation' => [
              MessageMenuAction(
                icon: Icons.gif_box_outlined,
                label: l10n.chatSaveGif,
                onTap: () => _saveMessageMedia(message, sticker: false),
              ),
            ],
            _ => const <MessageMenuAction>[],
          },
        MessageMenuAction(
          icon: Icons.check_circle_outline,
          label: l10n.chatSelectMessage,
          onTap: () => _toggleSelection(message),
        ),
        if (mine)
          MessageMenuAction(
            icon: Icons.delete_outline_rounded,
            label: l10n.delete,
            destructive: true,
            onTap: () =>
                _runChatAction(() => repository.deleteMessage(message.id)),
          )
        else
          MessageMenuAction(
            icon: Icons.flag_outlined,
            label: l10n.reportSubmitTitle,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SubmitReportScreen(
                  target: ReportTargetContext.message(
                    messageId: message.id,
                    conversationId: message.conversationId,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _saveMessageMedia(
    ChatMessage message, {
    required bool sticker,
  }) async {
    final id = message.attachmentIds.first;
    final l10n = context.l10n;
    try {
      if (sticker) {
        await ref
            .read(apiClientProvider)
            .dio
            .put<void>('/stickers/media/$id/favorite');
      } else {
        await ref.read(chatRepositoryProvider).setGifSaved(id, true);
      }
      if (mounted) {
        _notice(sticker ? l10n.chatStickerFavorited : l10n.chatGifSaved);
      }
    } catch (_) {
      if (mounted) {
        _notice(sticker ? l10n.chatFavoriteFailed : l10n.chatGifSaveFailed);
      }
    }
  }

  Future<void> _toggleReaction(ChatMessage message, String emoji) async {
    if (!_changingReactions.add(message.id)) return;
    try {
      final repository = ref.read(chatRepositoryProvider);
      final latest =
          ref
              .read(messagesProvider(message.conversationId))
              .valueOrNull
              ?.where((item) => item.id == message.id)
              .firstOrNull ??
          message;
      if (latest.deletedAt != null) return;
      await _runChatAction(
        () => latest.myReaction == emoji
            ? repository.removeReaction(message.id, emoji)
            : repository.addReaction(message.id, emoji),
      );
    } finally {
      _changingReactions.remove(message.id);
    }
  }

  void _toggleSelection(ChatMessage message) {
    if (_selectionBusy) return;
    if (_selectedMessageIds.isEmpty) _selectionFocusNode.requestFocus();
    setState(() {
      if (!_selectedMessageIds.remove(message.id)) {
        _selectedMessageIds.add(message.id);
      }
    });
  }

  void _clearSelection() => setState(_selectedMessageIds.clear);

  void _replaceSelection(Set<String> ids) {
    if (_selectionBusy) return;
    if (_selectedMessageIds.isEmpty && ids.isNotEmpty) {
      _selectionFocusNode.requestFocus();
    }
    setState(() {
      _selectedMessageIds
        ..clear()
        ..addAll(ids);
    });
  }

  Future<void> _runOnSelection(
    List<ChatMessage> messages,
    Future<void> Function(List<ChatMessage>, ValueChanged<String>) action,
  ) async {
    if (_selectionBusy || messages.isEmpty) return;
    final chat = widget.conversationId;
    setState(() => _selectionBusy = true);
    try {
      await action(messages, (id) {
        if (mounted && widget.conversationId == chat) {
          setState(() => _selectedMessageIds.remove(id));
        }
      });
    } finally {
      if (mounted && widget.conversationId == chat) {
        setState(() => _selectionBusy = false);
      }
    }
  }

  Future<void> _deleteSelected(
    List<ChatMessage> messages,
    ValueChanged<String> onDeleted,
  ) async {
    final chat = widget.conversationId;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppDialog(
        title: Text(l10n.chatDeleteSelected),
        actions: [
          shadcn.OutlineButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          shadcn.DestructiveButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || widget.conversationId != chat) return;
    final repository = ref.read(chatRepositoryProvider);
    await _runChatAction(() async {
      for (final message in messages) {
        await repository.deleteMessage(message.id);
        onDeleted(message.id);
      }
    });
  }

  Future<void> _scrollToLatest() async {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(position.maxScrollExtent);
      return;
    }
    await _scrollController.animateTo(
      position.maxScrollExtent,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
    // Lazily built items can grow maxScrollExtent while animating; land on
    // the true end.
    if (mounted &&
        _scrollController.hasClients &&
        _scrollController.position.extentAfter > 1) {
      _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (_sendAnimationPending || MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final conversations =
        ref.watch(conversationsProvider).valueOrNull ?? const [];
    final conversation = conversations
        .where((item) => item.id == widget.conversationId)
        .firstOrNull;
    final history = messagesProvider(widget.conversationId);
    final messages = ref.watch(history);
    final firstPin = ref
        .watch(pinnedMessagesProvider(widget.conversationId))
        .valueOrNull
        ?.firstOrNull;
    ref.listen(history, (_, next) {
      final editing = _editing;
      final target = editing ?? _replyingTo;
      final items = next.valueOrNull;
      if (items == null || (target == null && _selectedMessageIds.isEmpty)) {
        return;
      }
      final deleted = {
        for (final item in items)
          if (item.deletedAt != null) item.id,
      };
      final clearContext = target != null && deleted.contains(target.id);
      if (!clearContext && !_selectedMessageIds.any(deleted.contains)) return;
      setState(() {
        _selectedMessageIds.removeAll(deleted);
        if (clearContext) {
          _editing = null;
          _replyingTo = null;
        }
      });
      if (clearContext && editing != null) _messageController.clear();
    });
    final peerReadSequence =
        ref
            .watch(peerReadSequenceProvider(widget.conversationId))
            .valueOrNull ??
        0;
    final repository = ref.read(chatRepositoryProvider);
    final recordingChat = widget.conversationId;
    final isPeerChat =
        conversation?.type == ConversationType.dm &&
        conversation?.isSavedMessages == false;
    final peerName =
        conversation == null ||
            conversation.isSavedMessages ||
            conversation.title.isEmpty
        ? null
        : chatTitle(context.l10n, conversation);
    final account = ref.read(authControllerProvider).state.account;
    final myId = account?.id;
    final myName = account?.displayName;
    final ordered = [...?messages.valueOrNull]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    ChatMessage? owner(String id) =>
        ordered.where((m) => m.attachmentIds.contains(id)).firstOrNull;
    ref
        .read(audioPlayerProvider)
        .setQueue(
          [for (final message in ordered) ...message.attachmentIds],
          (
            isAlive: () => mounted,
            showInChat: (id) {
              final message = owner(id);
              if (mounted && message != null) _jumpToMessage(message.id);
            },
            forward: (id) {
              final message = owner(id);
              if (mounted && message != null) _forwardMessages([message]);
            },
          ),
        );
    // A job is hidden as soon as its message is in the history.
    final uploads = [
      for (final job
          in ref.watch(uploadQueueProvider).jobsFor(widget.conversationId))
        if (job.mediaIds.length != job.items.length ||
            !ordered.any(
              (m) => job.mediaIds.every(m.attachmentIds.contains),
            ))
          job,
    ];
    final selecting = _selectedMessageIds.isNotEmpty;
    final selectedMessages = selecting
        ? (messages.valueOrNull ?? const <ChatMessage>[])
              .where(
                (item) =>
                    item.deletedAt == null &&
                    _selectedMessageIds.contains(item.id),
              )
              .toList()
        : const <ChatMessage>[];
    final channelName = conversation?.type == ConversationType.channel
        ? chatTitle(context.l10n, conversation!)
        : null;
    if (conversation?.type == ConversationType.group &&
        _memberNamesFor != widget.conversationId) {
      _memberNamesFor = widget.conversationId;
      unawaited(_loadMemberNames());
    }
    String? nonEmpty(String? value) =>
        value == null || value.isEmpty ? null : value;
    String? senderLabelFor(ChatMessage message) => switch (conversation?.type) {
      ConversationType.group =>
        message.isMine(myId) ? null : nonEmpty(_memberNames[message.senderId]),
      ConversationType.channel => nonEmpty(channelName),
      _ => null,
    };
    String? replyLabelFor(ChatMessage message) {
      final type = conversation?.type;
      if (type == null) return null;
      if (type == ConversationType.channel) return nonEmpty(channelName);
      if (message.isMine(myId)) return nonEmpty(myName);
      return type == ConversationType.group
          ? nonEmpty(_memberNames[message.senderId])
          : nonEmpty(peerName);
    }

    final header = _ChatHeader(
      conversation: conversation,
      showBack: true,
      onBack: () => context.canPop() ? context.pop() : context.go('/home'),
      memberNames: _memberNames,
      onAudioCall: isPeerChat
          ? () => context.push(
              CallRoutes.outgoingLocation(
                conversationId: widget.conversationId,
                kind: CallKind.audio,
                peerName: peerName,
              ),
            )
          : null,
      onVideoCall: isPeerChat
          ? () => context.push(
              CallRoutes.outgoingLocation(
                conversationId: widget.conversationId,
                kind: CallKind.video,
                peerName: peerName,
              ),
            )
          : null,
      onOpenProfile: isPeerChat
          ? () => context.pushNamed<void>(
              PeerProfileScreen.routeName,
              pathParameters: {'conversationId': widget.conversationId},
            )
          : null,
      onInfo: conversation == null || conversation.type == ConversationType.dm
          ? null
          : () => context.push('/home/communities/${widget.conversationId}'),
    );
    final content = Column(
      children: [
        // Keep the responsive header's height so selection never moves the list.
        IndexedStack(
          index: selecting ? 1 : 0,
          alignment: Alignment.center,
          children: [
            header,
            if (selecting)
              _Appear(
              child: IslandAppBar(
                title: Text(
                  context.l10n.chatSelectedCount(_selectedMessageIds.length),
                ),
                leading: AppIconButton(
                  icon: const AppIcon(Icons.close),
                  tooltip: context.l10n.close,
                  onPressed: _clearSelection,
                ),
                actions: [
                  AppIconButton(
                    icon: const AppIcon(Icons.forward_rounded),
                    tooltip: context.l10n.chatForward,
                    onPressed: _selectionBusy || selectedMessages.isEmpty
                        ? null
                        : () => _runOnSelection(
                            selectedMessages,
                            (items, onForwarded) => _forwardMessages(
                              items,
                              onForwarded: onForwarded,
                            ),
                          ),
                  ),
                  if (selectedMessages.isNotEmpty &&
                      selectedMessages.every((item) => item.isMine(myId)))
                    AppIconButton(
                      icon: AppIcon(
                        Icons.delete_outline,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      tooltip: context.l10n.delete,
                      onPressed: _selectionBusy
                          ? null
                          : () => _runOnSelection(
                              selectedMessages,
                              _deleteSelected,
                            ),
                    ),
                ],
              ),
              ),
          ],
        ),
        const AudioPlayerBar(),
        if (firstPin != null)
          _PinnedMessageBar(
            message: firstPin,
            onTap: () => _jumpToMessage(firstPin.id),
            onOpenAll: _showPinnedMessages,
          ),
        ReviewStateBanner(conversationId: widget.conversationId),
        if (_historyError)
          shadcn.Alert(
            title: Text(context.l10n.genericError),
            leading: const AppIcon(
              Icons.cloud_off_rounded,
              size: AppIconSize.md,
            ),
            content: shadcn.GhostButton(
              onPressed: _loadRecent,
              child: Text(context.l10n.retry),
            ),
          ),
        if (_historyLoading) const shadcn.LinearProgressIndicator(minHeight: 2),
        // The history pane keeps this slot across selection, the pinned bar,
        // and the composer. Without the key, switching the header widget type
        // makes the Column drop the unkeyed children, the list is built fresh,
        // and the scroll position snaps back to the top of the conversation.
        Expanded(
          key: const ValueKey('chat-history'),
          child: Stack(
            key: _historyKey,
            fit: StackFit.expand,
            children: [
              ChatBackdrop(
                child: messages.when(
                  loading: () =>
                      const ListSkeleton(bubbles: true),
                  error: (_, _) =>
                      Center(child: Text(context.l10n.genericError)),
                  data: (items) {
                    final visible = items
                        .where((item) => item.deletedAt == null)
                        .toList();
                    final lastId = visible.lastOrNull?.id;
                    if (_didInitialScroll &&
                        lastId != null &&
                        lastId != _lastVisibleMessageId &&
                        _scrollController.hasClients &&
                        _scrollController.position.extentAfter < 96) {
                      _scrollToBottom();
                    }
                    _lastVisibleMessageId = lastId;
                    if (conversation?.type == ConversationType.group &&
                        _memberNamesLoaded) {
                      var unknownSender = false;
                      for (final item in visible) {
                        if (!item.isMine(myId) &&
                            !_memberNames.containsKey(item.senderId) &&
                            _memberNameMisses.add(item.senderId)) {
                          unknownSender = true;
                        }
                      }
                      if (unknownSender) unawaited(_loadMemberNames());
                    }
                    if (!_didInitialScroll && visible.isNotEmpty) {
                      _didInitialScroll = true;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollController.hasClients) {
                          _scrollController.jumpTo(
                            _scrollController.position.maxScrollExtent,
                          );
                        }
                        final target = _pendingMessageId;
                        if (target != null && mounted) {
                          _pendingMessageId = null;
                          unawaited(_jumpToMessage(target));
                        }
                      });
                    }
                    final latestSequence = items
                        .map((item) => item.sequence ?? 0)
                        .fold(0, (a, b) => a > b ? a : b);
                    if (latestSequence > _lastMarkedRead) {
                      _lastMarkedRead = latestSequence;
                      unawaited(
                        ref
                            .read(chatRepositoryProvider)
                            .markRead(widget.conversationId, latestSequence),
                      );
                    }
                    if (_sendAnimationPending &&
                        _sendAnimationClientId == null) {
                      for (final item in visible.reversed) {
                        if (item.isMine(myId) &&
                            item.delivery == MessageDelivery.sending &&
                            item.clientMessageId != null &&
                            !_alreadySending.contains(item.clientMessageId)) {
                          _sendAnimationClientId = item.clientMessageId;
                          break;
                        }
                      }
                    }
                    String? sendAnimationTargetId;
                    if (_sendAnimationPending &&
                        _sendAnimationClientId != null) {
                      for (final item in visible) {
                        if (item.clientMessageId == _sendAnimationClientId) {
                          sendAnimationTargetId = item.id;
                          _sendAnimationMessage = item;
                          final reply = item.replyToId == null
                              ? null
                              : visible
                                    .where(
                                      (other) => other.id == item.replyToId,
                                    )
                                    .firstOrNull;
                          _sendAnimationReply = reply;
                          _sendAnimationShowReply =
                              item.replyToId != null &&
                              !items.any(
                                (other) =>
                                    other.id == item.replyToId &&
                                    other.deletedAt != null,
                              );
                          _sendAnimationSenderName = senderLabelFor(item);
                          _sendAnimationReplyName = reply == null
                              ? null
                              : replyLabelFor(reply);
                          _sendAnimationColorBySender =
                              conversation?.type == ConversationType.group;
                          _sendAnimationPeerReadSequence = peerReadSequence;
                        }
                      }
                    }
                    _sendAnimationTargetId = sendAnimationTargetId;
                    return _MessageList(
                      messages: visible,
                      pending: [
                        for (final job in uploads)
                          _pendingBubble(job, ordered),
                      ],
                      hiddenClientMessageId: _sendAnimationPending
                          ? _sendAnimationClientId
                          : null,
                      deletedIds: {
                        for (final item in items)
                          if (item.deletedAt != null) item.id,
                      },
                      peerReadSequence: peerReadSequence,
                      controller: _scrollController,
                      messageKeys: _messageKeys,
                      bubbleKeys: _bubbleKeys,
                      onJumpToMessage: _jumpToMessage,
                      accountId: myId,
                      colorBySender:
                          conversation?.type == ConversationType.group,
                      senderLabelFor: senderLabelFor,
                      senderAvatars: _memberAvatars,
                      replyLabelFor: replyLabelFor,
                      onLoadEarlier: () => _runChatAction(
                        () => ref
                            .read(chatRepositoryProvider)
                            .loadOlderMessages(widget.conversationId),
                      ),
                      onRetry: ref.read(chatRepositoryProvider).retryMessage,
                      selectedMessageIds: _selectedMessageIds,
                      onSelect: _toggleSelection,
                      onSelectionChanged: _replaceSelection,
                      onActions: (message, position) =>
                          _showMessageActions(message, position, conversation),
                      onReaction: _toggleReaction,
                      onReply: _canReply(conversation) ? _beginReply : null,
                      onVote: (messageId, option) => _runChatAction(
                        () => ref.read(chatRepositoryProvider).votePoll(
                          messageId,
                          [option],
                        ),
                      ),
                    );
                  },
                ),
              ),
              // Bottom-right "jump to latest" button (all chat types).
              Positioned(
                right: 12,
                bottom: 12,
                child: _ScrollToBottomButton(
                  key: ValueKey(widget.conversationId),
                  incoming: [
                    for (final item in messages.valueOrNull ?? const [])
                      if (!item.isMine(myId) && item.deletedAt == null)
                        item.sequence ?? 0,
                  ],
                  controller: _scrollController,
                  onPressed: _scrollToLatest,
                ),
              ),
            ],
          ),
        ),
        if (!selecting && _isReadOnlyChannel(conversation))
          const _ReadOnlyComposer()
        else if (!selecting)
          KeyedSubtree(
            key: _composerKey,
            child: _Composer(
              key: const ValueKey('chat-composer'),
              fieldKey: _composerFieldKey,
              sendButtonKey: _sendButtonKey,
              controller: _messageController,
              focusNode: _messageFocusNode,
              onChanged: _onChanged,
              onSend: _send,
              onAttach: _openMediaPicker,
              onToggleEmoji: _togglePanel,
              emojiOpen: _panelOpen,
              sessionId: widget.conversationId,
              onRecordStart: _pauseAudioForRecording,
              onVoice: _sendVoice,
              onRecordingChanged: (active) =>
                  repository.setRecording(recordingChat, active),
              contextMessage: _editing ?? _replyingTo,
              contextTitle: _editing != null || _replyingTo == null
                  ? null
                  : replyLabelFor(_replyingTo!),
              editing: _editing != null,
              panel: _panelOpen
                  ? ChatMediaPanel(
                      key: ValueKey('chat-panel-${_editing != null}'),
                      onPick: _onPanelPick,
                      onBackspace: _backspace,
                      emojiOnly: _editing != null,
                      initialIndex: _panelTab,
                      onTabChanged: (index) => _panelTab = index,
                    )
                  : null,
              onCancelContext: () {
                if (_editing != null) _messageController.clear();
                setState(() {
                  _editing = null;
                  _replyingTo = null;
                });
              },
            ),
          ),
      ],
    );
    return PopScope(
      canPop: !selecting && !_panelOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_panelOpen) {
          setState(() => _panelOpen = false);
        } else if (selecting) {
          _clearSelection();
        }
      },
      child: CallbackShortcuts(
        bindings: {
          if (selecting)
            const SingleActivator(LogicalKeyboardKey.escape): _clearSelection,
        },
        child: Focus(
          focusNode: _selectionFocusNode,
          child: widget.embedded
              ? ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: content,
                )
              : Scaffold(body: SafeArea(child: content)),
        ),
      ),
    );
  }
}

class _ChatHeader extends ConsumerWidget {
  const _ChatHeader({
    required this.conversation,
    required this.showBack,
    required this.onBack,
    this.memberNames = const {},
    this.onAudioCall,
    this.onVideoCall,
    this.onOpenProfile,
    this.onInfo,
  });

  final ChatConversation? conversation;
  final bool showBack;
  final VoidCallback onBack;
  final Map<String, String> memberNames;
  final VoidCallback? onAudioCall;
  final VoidCallback? onVideoCall;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chat = conversation;
    final title = chat == null ? l10n.chats : chatTitle(l10n, chat);
    final peerId = chat?.peerId;
    final peerStatus = peerId == null
        ? null
        : ref.watch(presenceProvider.select((statuses) => statuses[peerId]));
    final peerOnline = peerStatus?.isOnline ?? chat?.peerIsOnline ?? false;
    final subtitle = switch (chat?.type) {
      ConversationType.dm when !chat!.isSavedMessages => chatPresenceLabel(
        l10n,
        isOnline: peerOnline,
        lastSeen: peerStatus == null ? chat.peerLastSeen : peerStatus.lastSeen,
      ),
      ConversationType.group ||
      ConversationType.channel => l10n.membersCount(chat!.memberCount),
      _ => null,
    };
    final subtitleStyle = Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    Widget subtitleText(String text) => Text(
      text,
      textAlign: TextAlign.start,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: subtitleStyle,
    );
    final idleSubtitle = subtitle == null
        ? const SizedBox.shrink()
        : chat?.type != ConversationType.dm
        ? subtitleText(subtitle)
        // "5 minutes ago" has to keep counting while the chat stays open.
        : _MinuteTicker(
            builder: () => subtitleText(
              chatPresenceLabel(
                l10n,
                isOnline: peerOnline,
                lastSeen: peerStatus == null
                    ? chat!.peerLastSeen
                    : peerStatus.lastSeen,
              ),
            ),
          );
    final avatar = chat?.type == ConversationType.dm && peerId != null
        ? PresenceAvatar(
            userId: peerId,
            id: chat?.avatarId,
            isOnline: peerOnline,
            radius: 18,
            fallback: CircleAvatar(
              radius: 18,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: AppIcon(
                Icons.person_rounded,
                size: AppIconSize.md,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          )
        : ContactAvatar(
            id: chat?.avatarId,
            radius: 18,
            fallback: CircleAvatar(
              radius: 18,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: AppIcon(
                switch (chat?.type) {
                  ConversationType.group => Icons.group_rounded,
                  ConversationType.channel => Icons.campaign_rounded,
                  _ => Icons.person_rounded,
                },
                size: AppIconSize.md,
                color: Theme.of(context).colorScheme.onPrimary,
              ),
            ),
          );
    // Direct chats open the peer profile; groups and channels open their info
    // page, and there the whole bar is the tap target.
    final openDetails = onOpenProfile ?? onInfo;
    final avatarIsland = ToolbarAction(
      onTap: openDetails,
      child: Center(child: avatar),
    );
    final identity = ToolbarTitle(
      onTap: openDetails,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            textAlign: TextAlign.start,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (chat == null)
            idleSubtitle
          else
            ChatActivityText(
              conversationId: chat.id,
              isGroup: chat.type != ConversationType.dm,
              memberNames: memberNames,
              style: subtitleStyle,
              center: false,
              idle: idleSubtitle,
            ),
        ],
      ),
    );
    final bar = Container(
      constraints: const BoxConstraints(minHeight: IslandAppBar.height),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
        children: [
          if (showBack) ToolbarAction(child: AppBackButton(onPressed: onBack)),
          if (openDetails == null)
            avatarIsland
          else
            Tooltip(
              message: onOpenProfile != null
                  ? l10n.profile
                  : l10n.chatConversationInfo,
              child: avatarIsland,
            ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: openDetails == null
                  ? identity
                  : Tooltip(
                      message: onOpenProfile != null
                          ? l10n.viewProfile
                          : l10n.chatConversationInfo,
                      child: identity,
                    ),
            ),
          ),
          if (onAudioCall != null || onVideoCall != null)
            ToolbarAction(
              child: PopupMenuButton<VoidCallback>(
                tooltip: l10n.chatMoreActions,
                icon: const AppIcon(Icons.more_vert_rounded),
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  for (final (action, icon, label) in [
                    (onAudioCall, Icons.call_outlined, l10n.callAudioCall),
                    (onVideoCall, Icons.videocam_outlined, l10n.callVideoCall),
                  ])
                    if (action != null)
                      PopupMenuItem<VoidCallback>(
                        value: action,
                        child: Row(
                          spacing: 12,
                          children: [
                            AppIcon(icon, size: AppIconSize.md),
                            Text(label),
                          ],
                        ),
                      ),
                ],
              ),
            ),
        ],
        ),
      ),
    );
    if (onOpenProfile != null || onInfo == null) return bar;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onInfo,
        child: bar,
      ),
    );
  }
}

/// Rebuilds its child every minute. It owns its timer, so it can be removed and
/// shown again (as the header does while the peer is typing) any number of times.
class _MinuteTicker extends StatefulWidget {
  const _MinuteTicker({required this.builder});

  final Widget Function() builder;

  @override
  State<_MinuteTicker> createState() => _MinuteTickerState();
}

class _MinuteTickerState extends State<_MinuteTicker> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder();
}

class _PinnedMessageBar extends StatelessWidget {
  const _PinnedMessageBar({
    required this.message,
    required this.onTap,
    required this.onOpenAll,
  });

  final ChatMessage message;
  final VoidCallback onTap;
  final VoidCallback onOpenAll;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 7, 12, 7),
      child: shadcn.Card(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: Row(
          children: [
            Expanded(
              child: AppActionRow(
                onPressed: onTap,
                leading: AppIcon(
                  Icons.push_pin_rounded,
                  size: AppIconSize.md,
                  color: scheme.primary,
                ),
                title: Text(
                  l10n.chatPinnedMessages,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  chatMessagePreview(l10n, message),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            AppIconButton(
              onPressed: onOpenAll,
              tooltip: l10n.chatPinnedMessages,
              icon: const AppIcon(Icons.view_list_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinnedMessagesPage extends ConsumerWidget {
  const _PinnedMessagesPage({
    required this.conversationId,
    required this.onOpenMessage,
  });

  final String conversationId;
  final ValueChanged<String> onOpenMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final provider = pinnedMessagesProvider(conversationId);
    final pins = ref.watch(provider);
    final messages = pins.valueOrNull ?? const <ChatMessage>[];
    return Scaffold(
      appBar: IslandAppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Flexible(child: Text(l10n.chatPinnedMessages)),
            if (pins.hasValue)
              shadcn.SecondaryBadge(
                child: Text(
                  MaterialLocalizations.of(
                    context,
                  ).formatDecimal(messages.length),
                ),
              ),
          ],
        ),
      ),
      body: pins.hasError
          ? Center(
              child: shadcn.GhostButton(
                onPressed: () => ref.invalidate(provider),
                child: Text(l10n.retry),
              ),
            )
          : !pins.hasValue
          ? const ListSkeleton()
          : messages.isEmpty
          ? Center(child: Text(l10n.chatNoPinned))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final message = messages[index];
                final time = MaterialLocalizations.of(context).formatTimeOfDay(
                  TimeOfDay.fromDateTime(message.createdAt.toLocal()),
                  alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                    context,
                  ),
                );
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          14,
                          11,
                          14,
                          9,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHigh,
                          borderRadius: const BorderRadiusDirectional.only(
                            topStart: Radius.circular(AppRadius.bubble),
                            topEnd: Radius.circular(AppRadius.bubble),
                            bottomStart: Radius.circular(AppRadius.bubbleTail),
                            bottomEnd: Radius.circular(AppRadius.bubble),
                          ),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              chatMessagePreview(l10n, message),
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 7),
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                time,
                                style: Theme.of(context).textTheme.labelSmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    AppIconButton(
                      tooltip: l10n.open,
                      onPressed: () {
                        Navigator.of(context).pop();
                        onOpenMessage(message.id);
                      },
                      icon: AppIcon(Icons.reply_rounded, color: scheme.primary),
                    ),
                  ],
                );
              },
            ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({
    required this.messages,
    required this.pending,
    required this.hiddenClientMessageId,
    required this.deletedIds,
    required this.peerReadSequence,
    required this.controller,
    required this.messageKeys,
    required this.bubbleKeys,
    required this.onJumpToMessage,
    required this.accountId,
    required this.colorBySender,
    required this.senderLabelFor,
    required this.senderAvatars,
    required this.replyLabelFor,
    required this.onLoadEarlier,
    required this.onRetry,
    required this.selectedMessageIds,
    required this.onSelect,
    required this.onSelectionChanged,
    required this.onActions,
    required this.onReaction,
    required this.onReply,
    required this.onVote,
  });

  final List<ChatMessage> messages;

  /// Bubbles of attachments still uploading, shown after the history.
  final List<Widget> pending;

  /// Kept in the layout but invisible while the send animation is in flight.
  final String? hiddenClientMessageId;
  final Set<String> deletedIds;
  final int peerReadSequence;
  final ScrollController controller;
  final Map<String, GlobalKey> messageKeys;
  final Map<String, GlobalKey> bubbleKeys;
  final ValueChanged<String> onJumpToMessage;
  final String? accountId;
  final bool colorBySender;
  final String? Function(ChatMessage) senderLabelFor;
  final Map<String, String?> senderAvatars;
  final String? Function(ChatMessage) replyLabelFor;
  final Future<void> Function() onLoadEarlier;
  final Future<void> Function(String) onRetry;
  final Set<String> selectedMessageIds;
  final ValueChanged<ChatMessage> onSelect;
  final ValueChanged<Set<String>> onSelectionChanged;
  final void Function(ChatMessage, Rect) onActions;
  final void Function(ChatMessage, String) onReaction;
  final ValueChanged<ChatMessage>? onReply;
  final Future<void> Function(String, int) onVote;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty && deletedIds.isEmpty && pending.isEmpty) {
      final scheme = Theme.of(context).colorScheme;
      return Center(
        child: Container(
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(20),
          constraints: const BoxConstraints(maxWidth: 280),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(AppRadius.surface),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              AppIcon(
                Icons.forum_outlined,
                size: AppIconSize.display,
                color: scheme.primary,
              ),
              Text(context.l10n.noChatsBody, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }
    final byId = {for (final message in messages) message.id: message};
    final list = ListView.builder(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 18),
      itemCount: messages.length + 1 + pending.length,
      itemBuilder: (context, index) {
        if (index > messages.length) {
          return pending[index - messages.length - 1];
        }
        if (index == 0) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: shadcn.GhostButton(
                onPressed: onLoadEarlier,
                child: Text(context.l10n.loadEarlier),
              ),
            ),
          );
        }
        final message = messages[index - 1];
        final previous = index > 1 ? messages[index - 2] : null;
        final showDate =
            previous == null ||
            !DateUtils.isSameDay(previous.createdAt, message.createdAt);
        final next = index < messages.length ? messages[index] : null;
        final joinTop = previous != null && _sameGroup(previous, message);
        final tail = next == null || !_sameGroup(message, next);
        final hidden =
            hiddenClientMessageId != null &&
            message.clientMessageId == hiddenClientMessageId;
        final item = Column(
          key: messageKeys.putIfAbsent(message.id, GlobalKey.new),
          children: [
            if (showDate) _DateSeparator(date: message.createdAt),
            DragSelectItem(
              id: message.id,
              child: _MessageBubble(
                message: message,
                bubbleKey: bubbleKeys.putIfAbsent(message.id, GlobalKey.new),
                peerReadSequence: peerReadSequence,
                reply: byId[message.replyToId],
                showReply:
                    message.replyToId != null &&
                    !deletedIds.contains(message.replyToId),
                senderName: joinTop ? null : senderLabelFor(message),
                joinTop: joinTop,
                tail: tail,
                gutter: !colorBySender || message.isMine(accountId)
                    ? null
                    : _SenderGutter(
                        show: tail,
                        avatarId: senderAvatars[message.senderId],
                        name: senderLabelFor(message) ?? '',
                      ),
                replyName: byId[message.replyToId] == null
                    ? null
                    : replyLabelFor(byId[message.replyToId]!),
                colorBySender: colorBySender,
                mine: message.isMine(accountId),
                selecting: selectedMessageIds.isNotEmpty,
                selected: selectedMessageIds.contains(message.id),
                onSelect: () => onSelect(message),
                onActions: (position) => onActions(message, position),
                onReaction: (emoji) => onReaction(message, emoji),
                onReply: onReply == null ? null : () => onReply!(message),
                onJumpToMessage: onJumpToMessage,
                onVote: (index) => onVote(message.id, index),
                onRetry: message.clientMessageId == null
                    ? null
                    : () => onRetry(message.clientMessageId!),
              ),
            ),
          ],
        );
        if (hidden) {
          return ExcludeSemantics(child: Opacity(opacity: 0, child: item));
        }
        final justArrived =
            !message.isMine(accountId) &&
            DateTime.now().difference(message.createdAt).inSeconds < 3 &&
            !MediaQuery.disableAnimationsOf(context);
        return justArrived ? _Appear(child: item) : item;
      },
    );
    final select = DragSelect(
      // Only delivered messages can be selected.
      ids: [
        for (final message in messages)
          if (message.delivery == MessageDelivery.sent) message.id,
      ],
      selected: selectedMessageIds,
      onChanged: onSelectionChanged,
      child: list,
    );
    return _FloatingDate(
      messages: messages,
      messageKeys: messageKeys,
      child: select,
    );
  }
}

/// Keeps the day of the topmost visible message on screen while scrolling.
class _FloatingDate extends StatefulWidget {
  const _FloatingDate({
    required this.messages,
    required this.messageKeys,
    required this.child,
  });

  final List<ChatMessage> messages;
  final Map<String, GlobalKey> messageKeys;
  final Widget child;

  @override
  State<_FloatingDate> createState() => _FloatingDateState();
}

class _FloatingDateState extends State<_FloatingDate> {
  DateTime? _date;
  Timer? _hide;

  bool _onScroll(ScrollUpdateNotification notification) {
    if (notification.depth != 0) return false;
    final box = context.findRenderObject()! as RenderBox;
    final top = box.localToGlobal(Offset.zero).dy;
    for (final message in widget.messages) {
      final item = widget.messageKeys[message.id]?.currentContext
          ?.findRenderObject();
      if (item is! RenderBox || !item.attached) continue;
      if (item.localToGlobal(Offset.zero).dy + item.size.height <= top) {
        continue;
      }
      _hide?.cancel();
      _hide = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _date = null);
      });
      if (_date == null || !DateUtils.isSameDay(_date, message.createdAt)) {
        setState(() => _date = message.createdAt);
      }
      break;
    }
    return false;
  }

  @override
  void dispose() {
    _hide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      NotificationListener<ScrollUpdateNotification>(
        onNotification: _onScroll,
        child: widget.child,
      ),
      if (_date case final date?)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: Center(child: _DateSeparator(date: date)),
            ),
          ),
        ),
    ],
  );
}

class _DateSeparator extends StatelessWidget {
  const _DateSeparator({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final label = DateUtils.isSameDay(now, date)
        ? context.l10n.today
        : DateUtils.isSameDay(now.subtract(const Duration(days: 1)), date)
        ? context.l10n.yesterday
        : context.l10n.jalaliDate(date);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(AppRadius.control),
        ),
        child: Text(label, style: Theme.of(context).textTheme.labelSmall),
      ),
    );
  }
}

(Color, Color) _composerColors(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final preset =
      Theme.of(context).extension<AppTokens>()?.preset ?? ThemePreset.basicBlue;
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (preset) {
    ThemePreset.professionalBlue =>
      dark
          ? (const Color(0xFF17212B), const Color(0xFF242F3D))
          : (Colors.white, const Color(0xFFF0F2F5)),
    _ => (scheme.surface, scheme.surfaceContainerHigh),
  };
}

/// Sender avatar next to the last bubble of a group, or an equal-width gap.
class _SenderGutter extends StatelessWidget {
  const _SenderGutter({
    required this.show,
    required this.avatarId,
    required this.name,
  });

  final bool show;
  final String? avatarId;
  final String name;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: SizedBox(
      width: 32,
      child: !show
          ? null
          : ExcludeSemantics(
              child: ContactAvatar(
                id: avatarId,
                radius: 16,
                fallback: CircleAvatar(
                  radius: 16,
                  child: Text(name.isEmpty ? '?' : name.characters.first),
                ),
              ),
            ),
    ),
  );
}

/// Scales the composer's trailing button in when it replaces the other one.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.padding, required this.child, super.key});

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutBack,
      child: child,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
    ),
  );
}

/// Short fade and rise used when something new appears.
class _Appear extends StatelessWidget {
  const _Appear({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, t, child) => Opacity(
      opacity: t,
      child: Transform.translate(offset: Offset(0, 8 * (1 - t)), child: child),
    ),
  );
}

/// Consecutive messages of one sender, close in time, read as one block.
bool _sameGroup(ChatMessage a, ChatMessage b) =>
    a.senderId == b.senderId &&
    DateUtils.isSameDay(a.createdAt, b.createdAt) &&
    b.createdAt.difference(a.createdAt).inMinutes < 5;

BorderRadius _bubbleRadius(
  bool mine, {
  bool joinTop = false,
  bool tail = true,
}) {
  const full = Radius.circular(AppRadius.bubble);
  const joined = Radius.circular(6);
  final top = joinTop ? joined : full;
  final bottom = tail ? const Radius.circular(AppRadius.bubbleTail) : joined;
  return BorderRadius.only(
    topLeft: mine ? full : top,
    topRight: mine ? top : full,
    bottomLeft: mine ? full : bottom,
    bottomRight: mine ? bottom : full,
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    this.bubbleKey,
    required this.peerReadSequence,
    required this.showReply,
    this.reply,
    this.senderName,
    this.joinTop = false,
    this.tail = true,
    this.gutter,
    this.replyName,
    this.colorBySender = false,
    required this.mine,
    required this.selecting,
    required this.selected,
    required this.onSelect,
    required this.onActions,
    required this.onReaction,
    required this.onReply,
    required this.onJumpToMessage,
    required this.onVote,
    this.onRetry,
  });

  final ChatMessage message;
  final Key? bubbleKey;
  final int peerReadSequence;
  final ChatMessage? reply;
  final bool showReply;
  final String? senderName;
  final bool joinTop;
  final bool tail;

  /// Avatar column beside received group messages.
  final Widget? gutter;
  final String? replyName;
  final bool colorBySender;
  final bool mine;
  final bool selecting;
  final bool selected;
  final VoidCallback onSelect;
  final ValueChanged<Rect> onActions;
  final ValueChanged<String> onReaction;
  final VoidCallback? onReply;
  final ValueChanged<String> onJumpToMessage;
  final ValueChanged<int> onVote;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final failed = message.delivery == MessageDelivery.failed;
    final sent = message.delivery == MessageDelivery.sent;
    final radius = _bubbleRadius(mine, joinTop: joinTop, tail: tail);
    final alignment = mine ? Alignment.centerRight : Alignment.centerLeft;
    final surface = _MessageBubbleSurface(
      key: bubbleKey,
      message: message,
      peerReadSequence: peerReadSequence,
      reply: reply,
      showReply: showReply,
      senderName: senderName,
      joinTop: joinTop,
      tail: tail,
      replyName: replyName,
      colorBySender: colorBySender,
      mine: mine,
      onJumpToMessage: onJumpToMessage,
      onReaction: onReaction,
      onVote: onVote,
    );
    // Only wrap while selecting: ExcludeFocus adds a focus node that would
    // otherwise sit between the message and its own activation focus.
    final bubble = IgnorePointer(
      ignoring: selecting,
      child: Padding(
        padding: EdgeInsets.only(bottom: sent ? 0 : 5),
        child: gutter == null
            ? (selecting ? ExcludeFocus(child: surface) : surface)
            : Row(
                textDirection: TextDirection.ltr,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  gutter!,
                  Flexible(
                    child: selecting ? ExcludeFocus(child: surface) : surface,
                  ),
                ],
              ),
      ),
    );
    final indicator = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ExcludeSemantics(
        child: AppIcon(
          selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
    );
    return Column(
      children: [
        // The interaction layer spans the full row width (so tapping the empty
        // space beside a bubble opens its menu); the bubble itself keeps its
        // own size and alignment inside it.
        _MessageInteraction(
          alignment: alignment,
          onActivate: switch ((sent, selecting)) {
            (true, false) => onActions,
            (true, true) => (_) => onSelect(),
            (false, false) when failed && onRetry != null => (_) => onRetry!(),
            _ => null,
          },
          onSecondaryTap: sent && !selecting ? onActions : null,
          onSelect: sent ? onSelect : null,
          onSwipeReply: sent && !selecting ? onReply : null,
          selected: selecting && sent ? selected : null,
          label: failed ? l10n.messageFailed : null,
          borderRadius: radius,
          child: selecting && sent
              ? Row(
                  textDirection: TextDirection.ltr,
                  children: [
                    if (mine) indicator,
                    Expanded(
                      child: Align(alignment: alignment, child: bubble),
                    ),
                    if (!mine) indicator,
                  ],
                )
              : bubble,
        ),
        // Space between consecutive messages (sent bubbles have no bottom
        // margin of their own, so the menu anchor stays exactly on the bubble).
        if (sent) SizedBox(height: tail ? 8 : 2),
      ],
    );
  }
}

/// The visual bubble itself, shared by the chat list and the send animation so
/// the flying bubble is a pixel-identical copy of the real message.
class _MessageBubbleSurface extends StatelessWidget {
  final bool joinTop;
  final bool tail;
  const _MessageBubbleSurface({
    super.key,
    required this.message,
    required this.peerReadSequence,
    required this.reply,
    required this.showReply,
    required this.senderName,
    this.joinTop = false,
    this.tail = true,
    required this.replyName,
    required this.colorBySender,
    required this.mine,
    this.onJumpToMessage,
    this.onReaction,
    this.onVote,
    this.attachments,
  });

  final ChatMessage message;
  final int peerReadSequence;
  final ChatMessage? reply;
  final bool showReply;
  final String? senderName;
  final String? replyName;
  final bool colorBySender;
  final bool mine;
  final ValueChanged<String>? onJumpToMessage;
  final ValueChanged<String>? onReaction;
  final ValueChanged<int>? onVote;

  /// Replaces the stored attachments while they are still uploading.
  final Widget? attachments;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final body = chatMessageBody(l10n, message);
    final forwardedBy = message.forwardFrom?['name']?.toString();
    final failed = message.delivery == MessageDelivery.failed;
    final bubbleColor = ChatBackdrop.bubbleColor(context, mine: mine);
    final radius = _bubbleRadius(mine, joinTop: joinTop, tail: tail);
    final hasText = body != null && body.isNotEmpty;
    final bodyDirection = hasText ? _textDirection(body) : TextDirection.ltr;
    final bodyStyle = TextStyle(
      color: failed
          ? scheme.onErrorContainer
          : ChatBackdrop.bubbleForeground(context, mine: mine),
      height: 1.35,
    );
    // Text, time and ticks share one row while the text takes at most two
    // lines (counting the space the time needs on the last line) and the
    // message has no reactions. Otherwise the time gets its own row below.
    // The time/ticks always sit on the app's end side, whatever language the
    // message is in. They only share the text's last line when the text runs
    // in the same direction as the app; otherwise they get their own row.
    final appDirection = Directionality.of(context);
    var inlineTime =
        message.poll == null &&
        hasText &&
        bodyDirection == appDirection &&
        message.attachmentIds.isEmpty &&
        message.reactions.isEmpty;
    if (inlineTime) {
      final scaler = MediaQuery.textScalerOf(context);
      final timeLabel = MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(message.createdAt.toLocal()),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
      final metaPainter = TextPainter(
        text: TextSpan(
          text: message.editedAt != null
              ? '$timeLabel · ${l10n.edited}'
              : timeLabel,
          style: const TextStyle(fontSize: AppTextSize.caption),
        ),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final metaWidth = metaPainter.width + (mine ? 20 : 0) + 10;
      final contentWidth =
          MediaQuery.sizeOf(context).width.clamp(280, 760) * 0.72 - 21;
      final measure =
          TextPainter(
              text: TextSpan(
                text: body,
                style: DefaultTextStyle.of(context).style.merge(bodyStyle),
                children: const [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.bottom,
                    child: SizedBox.shrink(),
                  ),
                ],
              ),
              textDirection: bodyDirection,
              textScaler: scaler,
            )
            ..setPlaceholderDimensions([
              PlaceholderDimensions(
                size: Size(metaWidth, 14),
                alignment: PlaceholderAlignment.bottom,
              ),
            ])
            ..layout(maxWidth: contentWidth);
      inlineTime = measure.computeLineMetrics().length <= 2;
    }

    Widget meta() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (failed)
          Text(
            l10n.messageFailed,
            style: TextStyle(color: scheme.onErrorContainer, fontSize: AppTextSize.caption),
          )
        else ...[
          Text(
            MaterialLocalizations.of(context).formatTimeOfDay(
              TimeOfDay.fromDateTime(message.createdAt.toLocal()),
              alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(
                context,
              ),
            ),
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: AppTextSize.caption),
          ),
          if (message.editedAt != null) ...[
            const SizedBox(width: 4),
            Text(
              '· ${l10n.edited}',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: AppTextSize.caption),
            ),
          ],
          if (mine) ...[
            const SizedBox(width: 5),
            AppIcon(
              message.delivery == MessageDelivery.sending
                  ? Icons.schedule_rounded
                  : message.sequence != null &&
                        message.sequence! <= peerReadSequence
                  ? Icons.done_all_rounded
                  : Icons.done_rounded,
              semanticLabel: message.delivery == MessageDelivery.sending
                  ? l10n.messageSending
                  : message.sequence != null &&
                        message.sequence! <= peerReadSequence
                  ? l10n.chatMessageSent
                  : l10n.chatMessageSent,
              size: AppIconSize.xs,
              color:
                  message.sequence != null &&
                      message.sequence! <= peerReadSequence
                  ? scheme.primary
                  : scheme.onSurfaceVariant,
            ),
          ],
        ],
      ],
    );

    // Photos and videos without a caption carry the time on the picture.
    final mediaOnly =
        !failed &&
        !hasText &&
        message.poll == null &&
        message.reactions.isEmpty &&
        message.attachmentIds.isNotEmpty &&
        const {'image', 'photo', 'video'}.contains(message.type);
    final fullBleed =
        mediaOnly &&
        senderName == null &&
        !showReply &&
        message.forwardFrom == null;

    Widget reactionRow({TextDirection? textDirection}) => Wrap(
      textDirection: textDirection,
      spacing: 5,
      runSpacing: 4,
      children: [
        for (final entry in message.reactions.entries)
          _ReactionPill(
            emoji: entry.key,
            count: entry.value,
            mine: message.myReaction == entry.key,
            onTap: onReaction == null ? null : () => onReaction!(entry.key),
          ),
      ],
    );

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Only reserves the space; the visible name is laid over it below so
        // it can start from the left in both app directions.
        if (senderName != null)
          Visibility(
            visible: false,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: _SenderName(senderName!, color: scheme.primary),
          ),
        if (showReply)
          _ReplyQuote(
            message.replyToId!,
            reply,
            senderName: replyName,
            nameColor: colorBySender && reply != null
                ? _senderColor(scheme, reply!.senderId)
                : scheme.primary,
            onTap: onJumpToMessage == null
                ? null
                : () => onJumpToMessage!(message.replyToId!),
          ),
        if (message.forwardFrom != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              forwardedBy == null || forwardedBy.isEmpty
                  ? l10n.chatForwardedMessage
                  : l10n.chatForwardedFrom('\u2068$forwardedBy\u2069'),
              style: Theme.of(
                context,
              ).textTheme.labelMedium?.copyWith(color: scheme.primary),
            ),
          ),
        if (message.poll != null)
          _PollContent(poll: message.poll!, onVote: onVote ?? (_) {})
        else ...[
          if (message.attachmentIds.isNotEmpty) ...[
            if (attachments case final pending?)
              pending
            else if (message.type == 'sticker' || message.type == 'voice')
              ...message.attachmentIds.map(
                (id) => _AttachmentContent(type: message.type, mediaId: id),
              )
            else
              MessageAttachments(
                ids: message.attachmentIds,
                label: localizedMessageType(l10n, message.type),
              ),
            if (hasText) const SizedBox(height: 8),
          ],
          if (hasText)
            Directionality(
              textDirection: bodyDirection,
              child: inlineTime
                  ? Text.rich(
                      TextSpan(
                        text: body,
                        style: bodyStyle,
                        children: [
                          WidgetSpan(
                            alignment: PlaceholderAlignment.bottom,
                            child: ExcludeSemantics(
                              child: Opacity(
                                opacity: 0,
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: 10,
                                  ),
                                  child: meta(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Text(body, style: bodyStyle),
            ),
        ],
        if (message.reactions.isNotEmpty) ...[
          const SizedBox(height: 6),
          // Received messages only reserve the space here; the visible row
          // is laid over it below so it can start from the left.
          Visibility(
            visible: mine,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: reactionRow(),
          ),
        ],
        if (!inlineTime && !mediaOnly) ...[
          const SizedBox(height: 3),
          ExcludeSemantics(child: Opacity(opacity: 0, child: meta())),
        ],
      ],
    );
    final stacked = Stack(
      children: [
        column,
        if (senderName != null)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _SenderName(
                senderName!,
                color: colorBySender
                    ? _senderColor(scheme, message.senderId)
                    : scheme.primary,
              ),
            ),
          ),
        if (!mine && message.reactions.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                reactionRow(textDirection: TextDirection.ltr),
                // Same height as the time row underneath.
                const SizedBox(height: 3),
                Visibility(
                  visible: false,
                  maintainSize: true,
                  maintainAnimation: true,
                  maintainState: true,
                  child: meta(),
                ),
              ],
            ),
          ),
        // Always the end side of the app, regardless of the message language.
        if (!mediaOnly)
          PositionedDirectional(bottom: 0, end: 0, child: meta())
        else
          PositionedDirectional(
            bottom: 6,
            end: 6,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Colors.white,
                      BlendMode.srcIn,
                    ),
                    child: meta(),
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width.clamp(280, 760) * 0.72,
      ),
      padding: fullBleed
          ? const EdgeInsets.all(3)
          : const EdgeInsets.fromLTRB(11, 7, 10, 6),
      decoration: BoxDecoration(
        color: failed ? scheme.errorContainer : bubbleColor,
        borderRadius: radius,
      ),
      child: inlineTime ? IntrinsicWidth(child: stacked) : stacked,
    );
  }
}

class _MessageInteraction extends StatefulWidget {
  const _MessageInteraction({
    required this.child,
    required this.alignment,
    required this.borderRadius,
    this.label,
    this.selected,
    this.onActivate,
    this.onSecondaryTap,
    this.onSelect,
    this.onSwipeReply,
  });

  final Widget child;
  final AlignmentGeometry alignment;
  final BorderRadius borderRadius;
  final String? label;
  final bool? selected;
  final ValueChanged<Rect>? onActivate;
  final ValueChanged<Rect>? onSecondaryTap;
  final VoidCallback? onSelect;
  final VoidCallback? onSwipeReply;

  @override
  State<_MessageInteraction> createState() => _MessageInteractionState();
}

class _MessageInteractionState extends State<_MessageInteraction> {
  static const _replyThreshold = 48.0;
  static const _swipeLimit = 64.0;
  var _dragDistance = 0.0;
  var _dragging = false;
  var _showFocus = false;
  final _bubbleKey = GlobalKey();

  /// Rect of the bubble itself (not of the full-width tap area).
  Rect _bubbleRect() {
    final box =
        (_bubbleKey.currentContext ?? context).findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return Rect.zero;
    var rect = box.localToGlobal(Offset.zero) & box.size;
    final viewport = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (viewport is RenderBox && viewport.hasSize) {
      final visible = rect.intersect(
        viewport.localToGlobal(Offset.zero) & viewport.size,
      );
      if (visible.width > 0 && visible.height > 0) rect = visible;
    }
    return rect;
  }

  /// Takes a sharp snapshot of the bubble first so the menu can keep the
  /// message crisp above the blurred background, then runs [callback].
  Future<void> _run(ValueChanged<Rect>? callback) async {
    if (callback == null) return;
    final rect = _bubbleRect();
    await MessageMenuSnapshot.capture(_bubbleKey);
    if (!mounted) return;
    callback(rect);
  }

  void _activateAtCenter() => _run(widget.onActivate);

  void _resetSwipe() => setState(() {
    _dragging = false;
    _dragDistance = 0;
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final canActivate = widget.onActivate != null;
    final canSwipe = widget.onSwipeReply != null;
    final l10n = context.l10n;
    final swipe = _dragDistance.clamp(0.0, _swipeLimit);
    return FocusableActionDetector(
      enabled: canActivate,
      onShowFocusHighlight: (show) => setState(() => _showFocus = show),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _activateAtCenter();
            return null;
          },
        ),
      },
      child: Semantics(
        container: true,
        button: canActivate,
        label: widget.label,
        selected: widget.selected,
        onTap: canActivate ? _activateAtCenter : null,
        customSemanticsActions: {
          if (widget.onSelect != null && widget.selected == null)
            CustomSemanticsAction(label: l10n.chatSelectMessage):
                widget.onSelect!,
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTapUp: canActivate ? (_) => _run(widget.onActivate) : null,
          onSecondaryTapUp: widget.onSecondaryTap == null
              ? null
              : (_) => _run(widget.onSecondaryTap),
          onHorizontalDragStart: canSwipe
              ? (_) => setState(() => _dragging = true)
              : null,
          onHorizontalDragUpdate: canSwipe
              ? (details) =>
                    setState(() => _dragDistance -= details.primaryDelta!)
              : null,
          onHorizontalDragEnd: canSwipe
              ? (_) {
                  final reply = _dragDistance >= _replyThreshold;
                  _resetSwipe();
                  if (reply) widget.onSwipeReply?.call();
                }
              : null,
          onHorizontalDragCancel: canSwipe ? _resetSwipe : null,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (swipe > 0)
                Positioned.fill(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Opacity(
                      opacity: (swipe / _replyThreshold).clamp(0.0, 1.0),
                      child: AppIcon(
                        Icons.reply_rounded,
                        color: colors.primary,
                      ),
                    ),
                  ),
                ),
              AnimatedContainer(
                duration: _dragging || MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 130),
                curve: Curves.easeOutCubic,
                transform: Matrix4.translationValues(-swipe, 0, 0),
                child: Align(
                  alignment: widget.alignment,
                  child: RepaintBoundary(
                    key: _bubbleKey,
                    child: Container(
                      foregroundDecoration: _showFocus && canActivate
                          ? BoxDecoration(
                              borderRadius: widget.borderRadius,
                              border: Border.all(
                                color: colors.primary,
                                width: 2,
                              ),
                            )
                          : null,
                      child: widget.child,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A reaction chip inside the message bubble (Telegram style): emoji + count,
/// filled with the primary colour when it is the current user's reaction.
class _ReactionPill extends StatelessWidget {
  const _ReactionPill({
    required this.emoji,
    required this.count,
    required this.mine,
    required this.onTap,
  });

  final String emoji;
  final int count;
  final bool mine;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final format = MaterialLocalizations.of(context).formatDecimal;
    return Semantics(
      button: onTap != null,
      selected: mine,
      label: mine ? l10n.chatRemoveReaction(emoji) : l10n.chatReactWith(emoji),
      excludeSemantics: true,
      child: Material(
        color: mine ? scheme.primary : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.control),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            child: Text(
              '\u2068$emoji ${format(count)}\u2069',
              style: TextStyle(
                color: mine ? scheme.onPrimary : scheme.onSecondaryContainer,
                fontWeight: mine ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _senderColor(ColorScheme scheme, String key) {
  final palette = [scheme.primary, scheme.tertiary, scheme.secondary];
  var hash = 0;
  for (final unit in key.codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return palette[hash % palette.length];
}

class _SenderName extends StatelessWidget {
  const _SenderName(this.name, {required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Directionality(
        textDirection: _textDirection(name),
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: AppTextSize.small,
            fontWeight: FontWeight.w600,
            height: 1.25,
          ),
        ),
      ),
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote(
    this.id,
    this.cached, {
    required this.onTap,
    this.senderName,
    required this.nameColor,
  });

  final String id;
  final ChatMessage? cached;
  final VoidCallback? onTap;
  final String? senderName;
  final Color nameColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preview = cached == null
        ? context.l10n.chatViewOriginal
        : chatMessagePreview(context.l10n, cached!);

    return Padding(
      padding: const EdgeInsets.only(top: 1, bottom: 6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: shadcn.Button(
          style: const shadcn.ButtonStyle.ghost()
              .withPadding(padding: EdgeInsets.zero)
              .withBackgroundColor(color: nameColor.withValues(alpha: 0.12)),
          onPressed: onTap,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 3, color: nameColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (senderName != null)
                          Directionality(
                            textDirection: _textDirection(senderName!),
                            child: Text(
                              senderName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: nameColor,
                                fontSize: AppTextSize.small,
                                fontWeight: FontWeight.w600,
                                height: 1.25,
                              ),
                            ),
                          ),
                        Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurface.withValues(alpha: 0.82),
                            fontSize: AppTextSize.small,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PollContent extends StatelessWidget {
  const _PollContent({required this.poll, required this.onVote});

  final ChatPoll poll;
  final ValueChanged<int> onVote;

  @override
  Widget build(BuildContext context) {
    final total = poll.voteCounts.fold<int>(0, (sum, count) => sum + count);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 220),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            poll.question,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          for (var index = 0; index < poll.options.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: shadcn.OutlineButton(
                onPressed: poll.closedAt == null ? () => onVote(index) : null,
                child: Row(
                  children: [
                    Expanded(child: Text(poll.options[index])),
                    Text(
                      MaterialLocalizations.of(context).formatDecimal(
                        index < poll.voteCounts.length
                            ? poll.voteCounts[index]
                            : 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Text(
            context.l10n.chatPollVotes(total),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _AttachmentContent extends StatelessWidget {
  const _AttachmentContent({required this.type, required this.mediaId});

  final String type;
  final String mediaId;

  @override
  Widget build(BuildContext context) => AuthenticatedMediaTile(
    mediaId: mediaId,
    label: localizedMessageType(context.l10n, type),
    compact: type == 'sticker',
  );
}

/// Replaces the composer where the person is not allowed to post.
class _ReadOnlyComposer extends StatelessWidget {
  const _ReadOnlyComposer();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surface,
      child: SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              AppIcon(
                Icons.lock_outline_rounded,
                size: AppIconSize.sm,
                color: scheme.onSurfaceVariant,
              ),
              Flexible(
                child: Text(
                  channelReadOnlyNotice(context.l10n),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Telegram-style message bar.
///
/// A rounded field with the emoji toggle at its start and the paperclip at
/// its end, a round send button that slides in once there is text (it turns
/// into a check mark while editing), a reply / edit strip above the field and
/// the inline emoji, GIF and sticker [panel] below it.
class _Composer extends StatefulWidget {
  const _Composer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
    required this.onToggleEmoji,
    required this.emojiOpen,
    required this.contextMessage,
    required this.contextTitle,
    required this.editing,
    required this.onCancelContext,
    required this.sessionId,
    required this.onRecordStart,
    required this.onVoice,
    required this.onRecordingChanged,
    this.fieldKey,
    this.sendButtonKey,
    this.panel,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final Key? fieldKey;
  final Key? sendButtonKey;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onToggleEmoji;
  final bool emojiOpen;
  final ChatMessage? contextMessage;

  /// Name shown on the reply strip; falls back to the generic "Reply".
  final String? contextTitle;
  final bool editing;
  final VoidCallback onCancelContext;
  final Widget? panel;

  /// The conversation; a recording never carries over to another one.
  final String sessionId;
  final VoidCallback onRecordStart;
  final ValueChanged<VoiceRecording> onVoice;
  final ValueChanged<bool> onRecordingChanged;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> {
  double _keyboardHeight = 0;
  final _recorder = VoiceRecorderController();
  final _cancelDrag = ValueNotifier<double>(0);
  late final AppLifecycleListener _lifecycle;
  Timer? _recordingBeat;

  /// Bound to the chat where the recording started.
  ValueChanged<bool>? _recordingSignal;

  /// Tells the peer while the microphone is live, repeating so that their
  /// indicator does not expire.
  void _reportRecording() {
    final active = _recorder.isRecording && !_recorder.isPaused;
    if (active == (_recordingBeat != null)) return;
    if (!active) {
      _stopReporting();
      return;
    }
    final signal = _recordingSignal = widget.onRecordingChanged;
    signal(true);
    _recordingBeat = Timer.periodic(
      const Duration(seconds: 3),
      (_) => signal(true),
    );
  }

  void _stopReporting() {
    if (_recordingBeat == null) return;
    _recordingBeat!.cancel();
    _recordingBeat = null;
    _recordingSignal?.call(false);
  }

  @override
  void initState() {
    super.initState();
    _recorder.addListener(_reportRecording);
    _lifecycle = AppLifecycleListener(
      onHide: () {
        if (_recorder.phase == VoicePhase.starting) {
          unawaited(_recorder.cancel());
        } else {
          _recorder.lock();
          unawaited(_recorder.pause());
        }
      },
    );
  }

  @override
  void didUpdateWidget(_Composer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionId != widget.sessionId ||
        (!oldWidget.editing && widget.editing)) {
      // Cancelling notifies listeners, which is not allowed during a build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_recorder.cancel());
      });
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stopReporting();
    _recorder.removeListener(_reportRecording);
    _recorder.dispose();
    _cancelDrag.dispose();
    super.dispose();
  }

  bool get _desktop => switch (defaultTargetPlatform) {
    TargetPlatform.android ||
    TargetPlatform.iOS ||
    TargetPlatform.fuchsia => false,
    _ => true,
  };

  /// Desktop and web: Enter sends, Shift+Enter inserts a new line.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!_desktop || event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (HardwareKeyboard.instance.isShiftPressed) return KeyEventResult.ignored;
    final composing = widget.controller.value.composing;
    if (composing.isValid && !composing.isCollapsed) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) widget.onSend();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (Color barColor, Color fieldColor) = _composerColors(context);
    final instant = MediaQuery.disableAnimationsOf(context);
    final duration = instant
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    if (inset > 120) _keyboardHeight = inset;
    final panelHeight = (_keyboardHeight > 0 ? _keyboardHeight : 300.0)
        .clamp(260.0, 360.0)
        .toDouble();

    final contextMessage = widget.contextMessage;
    final Widget contextStrip = contextMessage == null
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 4, 0),
            child: Row(
              children: [
                AppIcon(
                  widget.editing ? Icons.edit_rounded : Icons.reply_rounded,
                  size: AppIconSize.lg,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Container(
                  width: 2,
                  height: 36,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.editing
                            ? l10n.chatEditingMessage
                            : (widget.contextTitle ?? l10n.chatReply),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        chatMessagePreview(l10n, contextMessage),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AppIconButton(
                  size: 44,
                  onPressed: widget.onCancelContext,
                  tooltip: l10n.cancel,
                  icon: AppIcon(
                    Icons.close_rounded,
                    size: AppIconSize.md,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          );

    final bar = ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _recorder]),
      builder: (context, _) {
        final value = widget.controller.value;
        final hasText = value.text.trim().isNotEmpty;
        final recording = _recorder.isRecording;
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(8, 6, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Stack(
                  children: [
                    // The field stays mounted under the recording strip so
                    // that the keyboard does not close.
                    IgnorePointer(
                      ignoring: recording,
                      child: Opacity(
                        opacity: recording ? 0 : 1,
                        child: DecoratedBox(
                          key: widget.fieldKey,
                          decoration: BoxDecoration(
                            color: fieldColor,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                AppIconButton(
                                  tooltip: l10n.chatEmoji,
                                  onPressed: widget.onToggleEmoji,
                                  icon: SwmIcon(
                                    widget.emojiOpen ? 'cross' : 'emote-smile',
                                    size: AppIconSize.lg,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                Expanded(
                                  child: Focus(
                                    canRequestFocus: false,
                                    skipTraversal: true,
                                    onKeyEvent: _onKey,
                                    child: TextField(
                                      controller: widget.controller,
                                      focusNode: widget.focusNode,
                                      readOnly: recording,
                                      minLines: 1,
                                      maxLines: 6,
                                      textDirection: _composerDirection(
                                        value.text,
                                      ),
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      keyboardType: TextInputType.multiline,
                                      textInputAction: TextInputAction.newline,
                                      style: theme.textTheme.bodyLarge
                                          ?.copyWith(color: scheme.onSurface),
                                      cursorColor: scheme.primary,
                                      onChanged: widget.onChanged,
                                      decoration: InputDecoration(
                                        hintText: l10n.messageHint,
                                        hintStyle: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                        filled: false,
                                        isCollapsed: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 2,
                                              vertical: 14,
                                            ),
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        disabledBorder: InputBorder.none,
                                        errorBorder: InputBorder.none,
                                        focusedErrorBorder: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                ),
                                AppIconButton(
                                  tooltip: l10n.attach,
                                  onPressed: widget.editing
                                      ? null
                                      : widget.onAttach,
                                  icon: SwmIcon(
                                    'attachment',
                                    size: AppIconSize.lg,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (recording)
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: fieldColor,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: VoiceRecordStrip(
                            recorder: _recorder,
                            cancelDrag: _cancelDrag,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              AnimatedSize(
                duration: duration,
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional.centerStart,
                child:
                    hasText ||
                        (widget.editing &&
                            (widget.contextMessage?.attachmentIds.isNotEmpty ??
                                false))
                    ? _PopIn(
                        key: const ValueKey('send'),
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: _SendButton(
                          key: widget.sendButtonKey,
                          editing: widget.editing,
                          onPressed: widget.onSend,
                        ),
                      )
                    : widget.editing
                    ? const SizedBox.shrink()
                    : _PopIn(
                        key: const ValueKey('mic'),
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: VoiceButton(
                          recorder: _recorder,
                          cancelDrag: _cancelDrag,
                          onStart: widget.onRecordStart,
                          onRecorded: widget.onVoice,
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );

    return Material(
      color: barColor,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: contextStrip,
            ),
            bar,
            AnimatedSize(
              duration: duration,
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: widget.panel == null
                  ? const SizedBox(width: double.infinity)
                  : SizedBox(height: panelHeight, child: widget.panel),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round send button; shows a check mark while a message is being edited.
class _SendButton extends StatelessWidget {
  const _SendButton({
    super.key,
    required this.editing,
    required this.onPressed,
  });

  final bool editing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = context.l10n.sendMessage;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        enabled: true,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: Material(
          color: scheme.primary,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: SwmIcon(
                    editing ? 'check' : 'send-1',
                    key: ValueKey(editing),
                    size: AppIconSize.lg,
                    color: scheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Direction of the first strongly directional letter, so a Latin message
/// typed in the Persian UI (or the reverse) aligns the way Telegram does.
/// Returns null for an empty or neutral text, which keeps the ambient one.
TextDirection? _composerDirection(String text) {
  for (final rune in text.runes) {
    if ((rune >= 0x0590 && rune <= 0x08FF) ||
        (rune >= 0xFB1D && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF)) {
      return TextDirection.rtl;
    }
    if ((rune >= 0x41 && rune <= 0x5A) ||
        (rune >= 0x61 && rune <= 0x7A) ||
        (rune >= 0xC0 && rune <= 0x24F)) {
      return TextDirection.ltr;
    }
  }
  return null;
}

TextDirection _textDirection(String value) =>
    RegExp(r'[\u0600-\u06FF]').hasMatch(value)
    ? TextDirection.rtl
    : TextDirection.ltr;

/// Round "scroll to latest" button shown once the list is scrolled away from
/// the newest message.
class _ScrollToBottomButton extends StatefulWidget {
  const _ScrollToBottomButton({
    super.key,
    required this.incoming,
    required this.controller,
    required this.onPressed,
  });

  final ScrollController controller;
  final VoidCallback onPressed;

  /// Sequence numbers of the messages received in this conversation.
  final List<int> incoming;

  @override
  State<_ScrollToBottomButton> createState() => _ScrollToBottomButtonState();
}

class _ScrollToBottomButtonState extends State<_ScrollToBottomButton> {
  /// Newest message that was on screen before the user scrolled away.
  int? _seen;

  static const _showAfter = 240.0;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = Localizations.localeOf(context).languageCode == 'fa'
        ? 'رفتن به آخرین پیام'
        : 'Scroll to latest message';
    final instant = MediaQuery.disableAnimationsOf(context);
    final duration = instant
        ? Duration.zero
        : const Duration(milliseconds: 160);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final visible =
            controller.hasClients &&
            controller.position.hasContentDimensions &&
            controller.position.extentAfter > _showAfter;
        final latest = widget.incoming.fold(0, (a, b) => a > b ? a : b);
        if (!visible || _seen == null) _seen = latest;
        final unread = widget.incoming.where((n) => n > _seen!).length;
        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: duration,
            child: AnimatedScale(
              scale: visible ? 1 : 0.8,
              duration: duration,
              curve: Curves.easeOutBack,
              child: Semantics(
                button: true,
                label: label,
                excludeSemantics: true,
                child: Tooltip(
                  message: label,
                  child: Badge(
                    isLabelVisible: unread > 0,
                    label: Text(
                      MaterialLocalizations.of(context).formatDecimal(unread),
                    ),
                    backgroundColor: scheme.primary,
                    textColor: scheme.onPrimary,
                    child: Material(
                    color: scheme.surfaceContainerHigh,
                    elevation: 4,
                    shadowColor: Colors.black54,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: widget.onPressed,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: AppIcon(
                          Icons.keyboard_arrow_down_rounded,
                          size: AppIconSize.lg,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
