import 'dart:convert';
import 'dart:ui' show PointerDeviceKind, SemanticsAction;

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/app/theme/app_theme.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/core/media/authenticated_media.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/media/playback.dart';
import 'package:university_messenger/core/network/api_client.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/features/chats/domain/chat_models.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

import 'support/active_account_repository.dart';

void main() {
  testWidgets(
    'attachments open in the animated viewer and download with auth',
    (tester) async {
      _compact(tester);
      final client = _mediaClient(_activeTokens());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [mediaClientProvider.overrideWithValue(client)],
          child: MaterialApp(
            locale: const Locale('en'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => shadcn.ShadcnLayer(
              theme: AppTheme.design(ThemePreset.basicBlue, Brightness.light),
              child: child!,
            ),
            home: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    AuthenticatedMediaTile(mediaId: 'image'),
                    AuthenticatedMediaTile(mediaId: 'video'),
                    AuthenticatedMediaTile(mediaId: 'file'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('photo.png'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final header = find.byType(IslandAppBar);
      final transition = ModalRoute.of(tester.element(header))!.animation!;
      expect(transition.value, inExclusiveRange(0.0, 1.0));
      await tester.pumpAndSettle();
      expect(find.text('photo.png'), findsOneWidget);

      final zoom = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      expect(zoom.transformationController!.value.getMaxScaleOnAxis(), 2);
      await tester.tap(find.byTooltip('Reset zoom'));
      await tester.pump();
      expect(zoom.transformationController!.value.getMaxScaleOnAxis(), 1);

      final download = find.descendant(
        of: header,
        matching: find.byTooltip('Download'),
      );
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(client.saved.single.id, 'image');
      expect(client.saved.single.bytes, _png);
      expect(client.contentRequests, ['/media/image']);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(header, findsNothing);

      await tester.tap(find.text('guide.pdf'));
      await tester.pumpAndSettle();
      expect(header, findsOneWidget);
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(client.contentRequests, ['/media/image']);
      await tester.tap(download);
      await tester.pumpAndSettle();
      expect(client.saved.last.id, 'file');
      expect(client.saved.last.bytes, _pdf);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(header, findsNothing);

      await tester.tap(find.text('clip.mp4'));
      await tester.pumpAndSettle();
      expect(find.byType(MediaPlayback), findsOneWidget);
      expect(download, findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(client.contentRequests, [
        '/media/image',
        '/media/file',
        '/media/video',
        '/media/video',
      ]);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(header, findsNothing);
      expect(client.requests, isNotEmpty);
      expect(
        client.requests.map((request) => request.headers['Authorization']),
        everyElement('Bearer access'),
      );
    },
  );

  for (final language in ['en', 'fa']) {
    testWidgets(
      'playback controls seek with pointer and keyboard ($language)',
      (tester) async {
        _compact(tester);
        const duration = Duration(seconds: 100);
        var position = const Duration(seconds: 10);
        var playing = false;
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) => shadcn.ShadcnLayer(
              theme: AppTheme.design(ThemePreset.basicBlue, Brightness.dark),
              child: child!,
            ),
            home: Scaffold(
              body: Center(
                child: StatefulBuilder(
                  builder: (context, setState) => PlaybackControls(
                    position: position,
                    duration: duration,
                    isPlaying: playing,
                    onToggle: () => setState(() => playing = !playing),
                    onSeek: (value) => setState(() => position = value),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final slider = find.byType(shadcn.Slider);
        final l10n = tester.element(slider).l10n;
        final positionSemantics = tester.getSemantics(
          find.bySemanticsLabel(l10n.mediaPlaybackPosition),
        );
        expect(positionSemantics.value, '0:10');
        expect(
          positionSemantics.getSemanticsData().hasAction(
            SemanticsAction.increase,
          ),
          isTrue,
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(find.byTooltip(l10n.mediaPause), findsOneWidget);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await tester.pumpAndSettle();
        expect(position, const Duration(seconds: 11));
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await tester.pumpAndSettle();
        expect(position, const Duration(seconds: 10));

        await tester.tap(slider, kind: PointerDeviceKind.mouse);
        await tester.pumpAndSettle();
        expect(position.inMilliseconds, closeTo(50000, 200));
        expect(find.text('0:50 / 1:40'), findsOneWidget);

        await tester.drag(slider, const Offset(60, 0));
        await tester.pumpAndSettle();
        expect(position.inSeconds, greaterThan(50));
      },
    );
  }

  testWidgets('own and peer photos use the same media viewer', (tester) async {
    _compact(tester);
    final tokens = _activeTokens();
    final client = _mediaClient(tokens);
    final database = AppDatabase(NativeDatabase.memory());
    final chats = LocalFirstChatRepository(
      database: database,
      accountId: () => ActiveAccountRepository.accountId,
      demoMode: true,
    );
    addTearDown(database.close);
    addTearDown(chats.dispose);
    await tester.runAsync(chats.initialize);
    final peer = ChatConversation.fromJson({
      'id': 'demo-sara',
      'type': 'dm',
      'owner_id': ActiveAccountRepository.accountId,
      'avatar_id': 'peer-photo',
      'peer_id': 'peer',
    });
    final settings = SettingsController(
      store: MemoryAppSettingsStore({
        SettingsController.localeKey: 'en',
        SettingsController.themeKey: ThemeMode.light.name,
        SettingsController.paletteKey: ThemePreset.basicRose.name,
      }),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsControllerProvider.overrideWith((_) => settings),
          tokenStoreProvider.overrideWithValue(tokens),
          accountCacheProvider.overrideWithValue(MemoryAccountCache()),
          authRepositoryProvider.overrideWithValue(
            ActiveAccountRepository(UserRole.student, avatarId: 'own-photo'),
          ),
          callBootstrapProvider.overrideWithValue(false),
          mediaClientProvider.overrideWithValue(client),
          chatRepositoryProvider.overrideWithValue(chats),
          conversationsProvider.overrideWith((_) => Stream.value([peer])),
        ],
        child: const UniversityMessengerApp(),
      ),
    );
    await tester.pumpAndSettle();

    Future<void> expectPhotoViewer({bool useSystemBack = false}) async {
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(find.text('Profile photo'), findsOneWidget);
      final viewer = tester.element(find.text('Profile photo'));
      final palette = AppTheme.design(ThemePreset.basicRose, Brightness.dark);
      expect(
        shadcn.Theme.of(viewer).colorScheme.primary,
        palette.colorScheme.primary,
      );
      expect(Theme.of(viewer).brightness, Brightness.dark);
      expect(find.byTooltip('Chats'), findsNothing);
      if (useSystemBack) {
        expect(await tester.binding.handlePopRoute(), isTrue);
      } else {
        await tester.tap(find.byTooltip('Close'));
      }
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    }

    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('My profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('View profile photo'));
    await expectPhotoViewer();
    expect(find.text('My profile'), findsOneWidget);

    expect(await tester.binding.handlePopRoute(), isTrue);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Chats'), findsOneWidget);
    await tester.tap(find.text('Sara Ahmadi'));
    await tester.pumpAndSettle();
    for (final language in ['en', 'fa', 'en']) {
      final changing = settings.setLocale(Locale(language));
      await tester.pumpAndSettle();
      await changing;
      final title = find.byType(ToolbarTitle);
      final l10n = tester.element(title).l10n;
      final back = find.byTooltip(l10n.back);
      final more = find.byTooltip(l10n.chatMoreActions);
      final avatar = find.byTooltip(l10n.profile);
      final center = tester.getCenter(title);
      final direction = language == 'fa' ? -1 : 1;
      expect(center.dy, closeTo(tester.getCenter(back).dy, 0.1));
      expect(center.dy, closeTo(tester.getCenter(more).dy, 0.1));
      expect((center.dx - tester.getCenter(avatar).dx) * direction, isPositive);
      expect((tester.getCenter(more).dx - center.dx) * direction, isPositive);
      await tester.tap(more);
      await tester.pumpAndSettle();
      expect(find.text(l10n.callAudioCall), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byTooltip('View profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('View profile photo'));
    await expectPhotoViewer(useSystemBack: true);
    expect(find.text('Sara Ahmadi'), findsOneWidget);
    expect(client.contentRequests, contains('/media/own-photo'));
    expect(client.contentRequests, contains('/media/peer-photo'));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });
}

void _compact(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(320, 680);
  addTearDown(tester.view.reset);
}

MemoryTokenStore _activeTokens() => MemoryTokenStore()
  ..value = const StoredTokens(accessToken: 'access', refreshToken: 'refresh');

_TestMediaClient _mediaClient(MemoryTokenStore tokens) {
  final api = ApiClient(tokenStore: tokens);
  addTearDown(api.dio.close);
  return _TestMediaClient(api);
}

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGMQz1wFAAHFASugpjOwAAAAAElFTkSuQmCC',
);
final _pdf = Uint8List.fromList(utf8.encode('%PDF-1.7'));

class _TestMediaClient extends MediaClient {
  _TestMediaClient(ApiClient api) : super(api) {
    api.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          requests.add(request);
          final id = request.path.split('/')[2];
          final (kind, mime, name) = switch (id) {
            'file' => ('document', 'application/pdf', 'guide.pdf'),
            'video' => ('video', 'video/mp4', 'clip.mp4'),
            _ => ('image', 'image/png', 'photo.png'),
          };
          final bytes = id == 'file' ? _pdf : _png;
          if (request.path.endsWith('/metadata')) {
            handler.resolve(
              Response(
                requestOptions: request,
                data: <String, dynamic>{
                  'id': id,
                  'kind': kind,
                  'mime': mime,
                  'original_name': name,
                  'size': bytes.length,
                },
              ),
            );
          } else if (id == 'video') {
            handler.reject(DioException(requestOptions: request));
          } else {
            handler.resolve(Response(requestOptions: request, data: bytes));
          }
        },
      ),
    );
  }

  final requests = <RequestOptions>[];
  final saved = <({String id, Uint8List bytes})>[];

  List<String> get contentRequests => [
    for (final request in requests)
      if (!request.path.endsWith('/metadata')) request.path,
  ];

  @override
  Future<String?> save(
    String mediaId, {
    MediaResource? resource,
    Uint8List? bytes,
    String? fallbackName,
  }) async {
    saved.add((id: mediaId, bytes: bytes ?? await download(mediaId)));
    return 'Downloads/${resource?.originalName ?? fallbackName}';
  }
}
