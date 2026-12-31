import 'package:university_messenger/core/widgets/list_skeleton.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/config/app_config.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/media/media_viewer.dart';
import 'package:university_messenger/core/storage/media_cache.dart';
import 'package:university_messenger/core/widgets/app_action_row.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/core/widgets/jalali_date_picker.dart';
import 'package:university_messenger/features/chats/chat_strings.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/features/people/banner_picker.dart';
import 'package:university_messenger/features/people/profile_api.dart';
import 'package:university_messenger/features/people/profile_banner.dart';
import 'package:university_messenger/features/people/shared_media_api.dart';
import 'package:university_messenger/features/people/shared_media_screen.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  static const path = '/home/profile';

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<ProfileScreen> {
  static const _photoLimit = 20;
  bool _busy = false;
  String? _error;

  Future<void> _update(Future<void> Function() save, String fallback) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await save();
    } catch (cause) {
      if (!mounted) return;
      final l10n = context.l10n;
      setState(() {
        _error = apiErrorCode(cause) == 'profile_photo_limit'
            ? l10n.profilePhotoLimit
            : localizedMediaError(l10n, cause, fallback);
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<String?> _uploadImage() async {
    final file = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: context.l10n.photo,
          extensions: const ['jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: const ['image/jpeg', 'image/png', 'image/webp'],
          uniformTypeIdentifiers: const [
            'public.jpeg',
            'public.png',
            'org.webmproject.webp',
          ],
        ),
      ],
    );
    if (!mounted || file == null) return null;
    final media = await ref.read(mediaClientProvider).upload(file);
    return media.id;
  }

  Future<void> _addPhoto() => _update(() async {
    final id = await _uploadImage();
    if (!mounted || id == null) return;
    await saveMyProfile(ref, path: '/users/me/photos/$id', method: 'PUT');
  }, context.l10n.photoUpdateError);

  Future<void> _photoOptions(String id, {required bool primary}) async {
    final l10n = context.l10n;
    final choice = await showModalBottomSheet<_PhotoAction>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (action, label, icon) in [
                (
                  _PhotoAction.view,
                  l10n.viewProfilePhoto,
                  Icons.open_in_full_rounded,
                ),
                if (!primary)
                  (
                    _PhotoAction.primary,
                    l10n.makePrimaryPhoto,
                    Icons.check_circle_outline,
                  ),
                (_PhotoAction.remove, l10n.removePhoto, Icons.delete_outline),
              ])
                AppActionRow(
                  title: Text(label),
                  leading: AppIcon(icon),
                  onPressed: () => Navigator.pop(sheetContext, action),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case _PhotoAction.view:
        await openMediaViewer(
          context,
          client: ref.read(mediaClientProvider),
          mediaId: id,
          title: l10n.profilePhoto,
          cacheCategory: MediaCacheKinds.profile,
          imageBytes: ref
              .read(
                mediaBytesProvider((id: id, category: MediaCacheKinds.profile)),
              )
              .valueOrNull,
        );
      case _PhotoAction.primary:
        await _update(
          () => saveMyProfile(
            ref,
            path: '/users/me/photos/$id/primary',
            method: 'PUT',
          ),
          l10n.photoUpdateError,
        );
      case _PhotoAction.remove:
        await _update(
          () => saveMyProfile(
            ref,
            path: '/users/me/photos/$id',
            method: 'DELETE',
          ),
          l10n.photoRemoveError,
        );
    }
  }

  Future<void> _chooseBanner({
    String? mediaId,
    BannerPreset? preset,
    String? pixels,
    String? avatarId,
  }) async {
    final l10n = context.l10n;
    final choice = await showBannerPicker(
      context,
      mediaId: mediaId,
      preset: preset,
      pixels: pixels,
      avatarId: avatarId,
    );
    if (!mounted || choice == null) return;
    await _update(
      () async {
        switch (choice.action) {
          case BannerPickerAction.upload:
            final id = await _uploadImage();
            if (!mounted || id == null) return;
            await saveMyProfile(
              ref,
              changes: {
                'banner_media_id': id,
                'banner_preset': null,
                'banner_pixels': null,
              },
            );
          case BannerPickerAction.remove:
            await saveMyProfile(
              ref,
              changes: {
                'banner_media_id': null,
                'banner_preset': null,
                'banner_pixels': null,
              },
            );
          case BannerPickerAction.apply:
            await saveMyProfile(
              ref,
              changes: {
                'banner_media_id': null,
                'banner_preset': choice.preset?.id,
                'banner_pixels': choice.pixels,
              },
            );
        }
      },
      choice.action == BannerPickerAction.upload
          ? l10n.photoUpdateError
          : l10n.settingsSaveError,
    );
  }

  Future<void> _selectBirthday(DateTime? initial) async {
    final now = DateTime.now();
    final date = await showJalaliDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (!mounted || date == null) return;
    await _saveBirthday(date);
  }

  Future<void> _saveBirthday(DateTime? date) => _update(
    () => saveMyProfile(
      ref,
      changes: {'birthday': date?.toIso8601String().split('T').first},
    ),
    context.l10n.settingsSaveError,
  );

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(authControllerProvider).state.account;
    final l = context.l10n;
    if (account == null) {
      return Scaffold(appBar: IslandAppBar(title: Text(l.myProfile)));
    }
    final profile = account.profile;
    final photoIds = account.profilePhotoIds;
    final preset = BannerPreset.fromId(profile.bannerPreset);
    final pixels = profile.bannerPixels;
    final birthday = profile.birthday;
    return Scaffold(
      appBar: IslandAppBar(title: Text(l.myProfile)),
      body: _ProfileList(
        children: [
          _ProfileIdentity(
            avatarId: account.avatarId,
            bannerMediaId: profile.bannerMediaId,
            bannerPreset: preset,
            bannerPixels: pixels,
            name: account.displayName.isEmpty
                ? account.phone
                : account.displayName,
            textDirection: account.displayName.isEmpty
                ? TextDirection.ltr
                : null,
          ),
          const SizedBox(height: 12),
          Center(
            child: shadcn.OutlineButton(
              leading: const AppIcon(
                Icons.wallpaper_outlined,
                size: AppIconSize.md,
              ),
              onPressed: _busy
                  ? null
                  : () => _chooseBanner(
                      mediaId: profile.bannerMediaId,
                      preset: preset,
                      pixels: pixels,
                      avatarId: account.avatarId,
                    ),
              child: Text(l.changeProfileBanner),
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: 12),
            const shadcn.LinearProgressIndicator(),
          ],
          if (_error case final message?) ...[
            const SizedBox(height: 12),
            InlineError(message: message),
          ],
          const shadcn.Divider(height: 32),
          _PhotoGallery(
            photoIds: photoIds,
            onSelect: (id) =>
                _photoOptions(id, primary: id == account.avatarId),
            busy: _busy,
            detail: l.profilePhotoCount(photoIds.length),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: shadcn.SecondaryButton(
              onPressed: _busy || photoIds.length >= _photoLimit
                  ? null
                  : _addPhoto,
              leading: const AppIcon(
                Icons.add_a_photo_outlined,
                size: AppIconSize.md,
              ),
              child: Text(l.addProfilePhoto),
            ),
          ),
          const shadcn.Divider(height: 32),
          AppActionRow(
            leading: const AppIcon(Icons.cake_outlined),
            title: Text(
              birthday == null ? l.addProfileBirthday : l.profileBirthday,
            ),
            subtitle: birthday == null ? null : Text(l.jalaliDate(birthday)),
            trailing: AppIcon(
              birthday == null ? Icons.add : Icons.edit_outlined,
              size: AppIconSize.md,
            ),
            onPressed: _busy ? null : () => _selectBirthday(birthday),
          ),
          if (birthday != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: shadcn.GhostButton(
                onPressed: _busy ? null : () => _saveBirthday(null),
                child: Text(l.removeProfileBirthday),
              ),
            ),
          const shadcn.Divider(height: 32),
          if (account.handle case final handle?)
            _ProfileIdentifier(l.username, '@$handle'),
          _ProfileIdentifier(l.messengerId, account.id),
        ],
      ),
    );
  }
}

enum _PhotoAction { view, primary, remove }

class PeerProfileScreen extends ConsumerWidget {
  const PeerProfileScreen({required this.conversationId, super.key});

  static const routeName = 'chatPeerProfile';

  final String conversationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final conversations = ref.watch(conversationsProvider);
    final unavailable = Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(l10n.profileUnavailable, textAlign: TextAlign.center),
      ),
    );
    return Scaffold(
      appBar: IslandAppBar(title: Text(l10n.profile)),
      body: SafeArea(
        top: false,
        child: conversations.when(
          loading: () =>
              const ListSkeleton(),
          error: (_, _) => unavailable,
          data: (items) {
            final chat = items
                .where((item) => item.id == conversationId)
                .firstOrNull;
            if (chat == null ||
                chat.type != ConversationType.dm ||
                chat.isSavedMessages) {
              return unavailable;
            }
            final peerId = chat.peerId;
            final presence = peerId == null
                ? null
                : ref.watch(
                    presenceProvider.select((statuses) => statuses[peerId]),
                  );
            final peer = AppConfig.demoMode
                ? null
                : ref.watch(peerProfileProvider(conversationId));
            final profile = peer?.asData?.value;
            final photoIds = profile?.photoIds ?? const <String>[];
            final shared = AppConfig.demoMode
                ? null
                : ref.watch(sharedMediaSummaryProvider(conversationId));
            return _ProfileList(
              children: [
                _ProfileIdentity(
                  name: chatTitle(l10n, chat),
                  avatarId: profile == null ? chat.avatarId : profile.avatarId,
                  bannerMediaId: profile?.bannerMediaId,
                  bannerPreset: BannerPreset.fromId(profile?.bannerPreset),
                  bannerPixels: profile?.bannerPixels,
                  subtitle: chatPresenceLabel(
                    l10n,
                    isOnline:
                        presence?.isOnline ??
                        profile?.isOnline ??
                        chat.peerIsOnline,
                    lastSeen: presence != null
                        ? presence.lastSeen
                        : profile == null
                        ? chat.peerLastSeen
                        : profile.lastSeen,
                  ),
                ),
                if (peer?.isLoading == true)
                  const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: shadcn.LinearProgressIndicator(),
                  ),
                if (photoIds.length > 1) ...[
                  const shadcn.Divider(height: 32),
                  _PhotoGallery(photoIds: photoIds),
                ],
                const SizedBox(height: 24),
                _PeerInfoCard(
                  username: chat.handle,
                  birthday: profile?.birthday,
                  messengerId: peerId,
                ),
                if (shared != null) ...[
                  const SizedBox(height: 24),
                  if (shared.asData?.value.available
                      case final kinds? when kinds.isNotEmpty)
                    SizedBox(
                      height: MediaQuery.sizeOf(context).height * 0.7,
                      child: SharedMediaTabs(
                        conversationId: conversationId,
                        kinds: kinds,
                      ),
                    )
                  else
                    _SharedMediaSection(
                      conversationId: conversationId,
                      summary: shared,
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PeerInfoCard extends StatelessWidget {
  const _PeerInfoCard({this.username, this.birthday, this.messengerId});

  final String? username;
  final DateTime? birthday;
  final String? messengerId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final rows = <Widget>[
      if (username case final handle?)
        _InfoRow(
          value: '@$handle',
          label: l10n.username,
          copyTooltip: l10n.copyUsername,
          accent: true,
        ),
      if (birthday case final date?)
        _InfoRow(
          value: l10n.jalaliDate(
            nextBirthday(date, DateTime.now()),
            showYear: false,
          ),
          label: l10n.nextBirthday,
        ),
      if (messengerId case final id?)
        _InfoRow(value: id, label: l10n.messengerId, copyTooltip: l10n.copyId),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return shadcn.Card(
      theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, row) in rows.indexed) ...[
            if (index > 0)
              Divider(
                height: 1,
                thickness: 1,
                indent: 16,
                endIndent: 16,
                color: colors.outlineVariant,
              ),
            row,
          ],
        ],
      ),
    );
  }
}

/// A value with its label underneath. Rows with a [copyTooltip] copy the value
/// when tapped and show a copy icon, like the username in a chat app profile.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.value,
    required this.label,
    this.copyTooltip,
    this.accent = false,
  });

  final String value;
  final String label;
  final String? copyTooltip;
  final bool accent;

  static const _padding = EdgeInsets.symmetric(horizontal: 16, vertical: 8);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tooltip = copyTooltip;
    final title = Text(
      value,
      textDirection: tooltip == null ? null : TextDirection.ltr,
      style: accent
          ? TextStyle(color: colors.primary, fontWeight: FontWeight.w600)
          : null,
    );
    if (tooltip == null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: _padding,
          child: AppItemRow(title: title, subtitle: Text(label)),
        ),
      );
    }
    return AppActionRow(
      padding: _padding,
      title: title,
      subtitle: Text(label),
      trailing: Tooltip(
        message: tooltip,
        child: AppIcon(
          Icons.copy_outlined,
          size: AppIconSize.md,
          color: colors.onSurfaceVariant,
        ),
      ),
      onPressed: () => copyToClipboard(context, value),
    );
  }
}

/// Photo, video, file, music, link and GIF counts; each row opens its gallery.
class _SharedMediaSection extends ConsumerWidget {
  const _SharedMediaSection({
    required this.conversationId,
    required this.summary,
  });

  final String conversationId;
  final AsyncValue<SharedMediaSummary> summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return summary.when(
      loading: () => const SizedBox.shrink(),
      error: (_, _) => shadcn.Card(
        theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
        child: AppActionRow(
          leading: AppIcon(Icons.refresh, color: muted),
          title: Text(l10n.sharedMediaLoadError),
          subtitle: Text(l10n.retry),
          onPressed: () =>
              ref.invalidate(sharedMediaSummaryProvider(conversationId)),
        ),
      ),
      data: (data) {
        final kinds = data.available;
        if (kinds.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.sharedMedia,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
            shadcn.Card(
              theme: const shadcn.CardTheme(padding: EdgeInsets.all(4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final kind in kinds)
                    AppActionRow(
                      leading: AppIcon(
                        kind.icon,
                        size: AppIconSize.md,
                        color: muted,
                      ),
                      title: Text(kind.countLabel(l10n, data.countOf(kind))),
                      trailing: const _RowChevron(),
                      onPressed: () => context.pushNamed<void>(
                        SharedMediaScreen.routeName,
                        pathParameters: {'conversationId': conversationId},
                        queryParameters: {'kind': kind.id},
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RowChevron extends StatelessWidget {
  const _RowChevron();

  @override
  Widget build(BuildContext context) => AppIcon(
    Directionality.of(context) == TextDirection.rtl
        ? shadcn.LucideIcons.chevronLeft
        : shadcn.LucideIcons.chevronRight,
    size: AppIconSize.md,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );
}

class _ProfileList extends StatelessWidget {
  const _ProfileList({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: switch (children) {
          [final _ProfileIdentity identity, ...final rest] => CustomScrollView(
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _CollapsingIdentity(
                  identity,
                  MediaQuery.textScalerOf(context).scale(1),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(20),
                sliver: SliverList.list(children: rest),
              ),
            ],
          ),
          _ => ListView(padding: const EdgeInsets.all(20), children: children),
        },
      ),
    ),
  );
}

/// Telegram-like header: the large identity shrinks into a compact pinned row.
class _CollapsingIdentity extends SliverPersistentHeaderDelegate {
  const _CollapsingIdentity(this.identity, this.textScale);

  final _ProfileIdentity identity;
  final double textScale;

  @override
  double get minExtent => 72;

  @override
  double get maxExtent => 230 + 60 * textScale;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final collapsed = t > 0.7;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!collapsed)
              Opacity(
                opacity: 1 - t,
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: 0,
                  maxHeight: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    child: identity,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  spacing: 12,
                  children: [
                    ContactAvatar(
                      id: identity.avatarId,
                      radius: 22,
                      fallback: const CircleAvatar(
                        radius: 22,
                        child: AppIcon(Icons.person_outline),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        identity.name,
                        textDirection: identity.textDirection,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_CollapsingIdentity oldDelegate) => true;
}

class _PhotoGallery extends StatelessWidget {
  const _PhotoGallery({
    required this.photoIds,
    this.onSelect,
    this.detail,
    this.busy = false,
  });

  final List<String> photoIds;
  final ValueChanged<String>? onSelect;
  final String? detail;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.profilePhotos, style: theme.textTheme.titleMedium),
        ),
        if (detail case final text?)
          Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (photoIds.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, id) in photoIds.indexed)
                SizedBox.square(
                  dimension: 64,
                  child: Material(
                    color: theme.colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MediaThumbnail(
                          id,
                          label: l10n.profilePhoto,
                          openInViewer: onSelect == null,
                          cacheCategory: MediaCacheKinds.profile,
                        ),
                        if (onSelect != null)
                          Tooltip(
                            message: index == 0
                                ? l10n.mainProfilePhoto
                                : l10n.profilePhoto,
                            child: IconButton(
                              onPressed: busy ? null : () => onSelect!(id),
                              icon: const SizedBox.expand(),
                            ),
                          ),
                        if (onSelect != null && index == 0)
                          PositionedDirectional(
                            end: 4,
                            bottom: 4,
                            child: IgnorePointer(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  shape: BoxShape.circle,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.all(2),
                                  child: AppIcon(
                                    Icons.check,
                                    size: AppIconSize.xs,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _ProfileIdentity extends StatelessWidget {
  const _ProfileIdentity({
    required this.name,
    this.avatarId,
    this.bannerMediaId,
    this.bannerPreset,
    this.bannerPixels,
    this.textDirection,
    this.subtitle,
  });

  final String name;
  final String? avatarId;
  final String? bannerMediaId;
  final BannerPreset? bannerPreset;
  final String? bannerPixels;
  final TextDirection? textDirection;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 44),
            child: SizedBox(
              height: 150,
              child: ProfileBanner(
                mediaId: bannerMediaId,
                preset: bannerPreset,
                pixels: bannerPixels,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: ContactAvatar(
                id: avatarId,
                radius: 46,
                openInViewer: true,
                fallback: const CircleAvatar(
                  radius: 46,
                  child: AppIcon(Icons.person_outline, size: AppIconSize.xxl),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      Text(
        name,
        textDirection: textDirection,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      if (subtitle case final status?) ...[
        const SizedBox(height: 4),
        Text(
          status,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    ],
  );
}

class _ProfileIdentifier extends StatelessWidget {
  const _ProfileIdentifier(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: AppItemRow(
      title: Text(label),
      subtitle: SelectableText(value, textDirection: TextDirection.ltr),
      trailing: AppIconButton(
        tooltip: context.l10n.copyId,
        icon: const AppIcon(Icons.copy_outlined),
        onPressed: () => Clipboard.setData(ClipboardData(text: value)),
      ),
    ),
  );
}
