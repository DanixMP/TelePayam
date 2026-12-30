import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
// Replace the file chooser with in-memory files so length() needs no disk I/O.
// ignore: depend_on_referenced_packages
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/app.dart';
import 'package:university_messenger/app/providers.dart';
import 'package:university_messenger/app/settings_controller.dart';
import 'package:university_messenger/core/media/media_client.dart';
import 'package:university_messenger/core/network/api_client.dart';
import 'package:university_messenger/core/storage/app_database.dart';
import 'package:university_messenger/core/storage/token_store.dart';
import 'package:university_messenger/features/auth/data/account_cache.dart';
import 'package:university_messenger/features/auth/domain/account.dart';
import 'package:university_messenger/features/calls/presentation/call_providers.dart';
import 'package:university_messenger/features/chats/data/chat_api.dart';
import 'package:university_messenger/features/chats/data/local_first_chat_repository.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';

import 'support/active_account_repository.dart';

void main() {
  testWidgets(
    'composer reviews files and sends saved GIFs and personal stickers',
    (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 720);
      addTearDown(tester.view.reset);

      final original = FileSelectorPlatform.instance;
      FileSelectorPlatform.instance = _FileSelector();
      addTearDown(() => FileSelectorPlatform.instance = original);

      final tokenStore = MemoryTokenStore()
        ..value = const StoredTokens(
          accessToken: 'access',
          refreshToken: 'refresh',
        );
      final server = _PickerApi();
      final dio = Dio();
      addTearDown(dio.close);
      final api = ApiClient(tokenStore: tokenStore, dio: dio);
      dio.interceptors.add(InterceptorsWrapper(onRequest: server.handle));
      final media = _PickerMediaClient(api);
      final database = AppDatabase(NativeDatabase.memory());
      final repository = LocalFirstChatRepository(
        database: database,
        accountId: () => ActiveAccountRepository.accountId,
        api: ChatApi(api),
      );
      addTearDown(database.close);
      addTearDown(repository.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsControllerProvider.overrideWith(
              (_) => SettingsController(
                store: MemoryAppSettingsStore({
                  SettingsController.localeKey: 'en',
                }),
              ),
            ),
            tokenStoreProvider.overrideWithValue(tokenStore),
            apiClientProvider.overrideWithValue(api),
            mediaClientProvider.overrideWithValue(media),
            authRepositoryProvider.overrideWithValue(
              ActiveAccountRepository(UserRole.student),
            ),
            accountCacheProvider.overrideWithValue(MemoryAccountCache()),
            callBootstrapProvider.overrideWithValue(false),
            appDatabaseProvider.overrideWithValue(database),
            chatRepositoryProvider.overrideWithValue(repository),
          ],
          child: const UniversityMessengerApp(),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));

      Future<void> tap(Finder finder) async {
        await tester.tap(finder.hitTestable());
        await tester.pumpAndSettle();
      }

      Future<void> openPanel() => tap(find.byTooltip(l10n.chatEmoji));

      Future<void> dismissPanel() async {
        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Picker chat'));
      await tester.enterText(find.byType(TextField), 'Course notes');
      await tap(find.byTooltip(l10n.attach));
      await tap(find.text(l10n.chatBrowseFiles));
      expect(find.text('notes.pdf'), findsOneWidget);
      await tap(
        find.byTooltip(l10n.chatRemoveAttachment('\u2068discard.pdf\u2069')),
      );
      expect(find.text('discard.pdf'), findsNothing);
      expect(media.uploads, isEmpty);
      expect(server.sent, isEmpty);
      await tap(find.widgetWithText(shadcn.PrimaryButton, l10n.send));
      expect(media.uploads, ['notes.pdf']);
      expect(server.sent.single, containsPair('type', 'file'));
      expect(server.sent.single, containsPair('body', 'Course notes'));
      expect(server.sent.single, containsPair('attachment_ids', ['notes.pdf']));

      await openPanel();
      await tap(find.byTooltip(l10n.chatGifs));
      expect(find.text(l10n.chatFeaturedGifs), findsOneWidget);
      await tap(find.byTooltip(l10n.chatSaveGif));
      expect(find.text(l10n.chatSavedGifs), findsOneWidget);
      expect(server.sent, hasLength(1));
      await dismissPanel();
      await openPanel();
      await tap(find.byTooltip(l10n.chatGifs));
      expect(find.text(l10n.chatSavedGifs), findsOneWidget);

      // Image decoding can keep scheduling frames after the API has accepted
      // a message. Wait for each observable result instead of global idleness.
      Future<void> tapUntil(Finder target, bool Function() ready) async {
        await tester.tap(target.hitTestable());
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
          if (ready()) return;
        }
        fail('Timed out waiting for $target');
      }

      await tapUntil(
        find.byTooltip(l10n.chatSendGif),
        () => server.sent.length == 2,
      );
      expect(server.sent.last, containsPair('type', 'animation'));
      expect(
        server.sent.last,
        containsPair('attachment_ids', ['featured.gif']),
      );

      final stickers = find.byTooltip(l10n.chatStickers);
      final addSticker = find.text(l10n.chatAddSticker);
      final sendSticker = find.byTooltip(l10n.chatSendSticker);
      bool visible(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;
      await tapUntil(stickers, () => visible(addSticker));
      await tapUntil(addSticker, () => visible(sendSticker));
      expect(media.uploads, ['notes.pdf', 'sticker.png']);
      expect(server.sticker, containsPair('media_id', 'sticker.png'));
      expect(find.text(l10n.chatMyStickers), findsOneWidget);
      expect(server.sent, hasLength(2));
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(stickers, findsNothing);
      await tapUntil(find.byTooltip(l10n.chatEmoji), () => visible(stickers));
      await tapUntil(stickers, () => visible(sendSticker));
      expect(find.text(l10n.chatMyStickers), findsOneWidget);
      await tapUntil(sendSticker, () => server.recentSticker != null);
      expect(server.sent, hasLength(3));
      expect(server.sent.last, containsPair('type', 'sticker'));
      expect(server.sent.last, containsPair('attachment_ids', ['sticker.png']));
      expect(server.recentSticker, 'personal-sticker');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(Duration.zero);
    },
  );
}

class _FileSelector extends FileSelectorPlatform {
  @override
  Future<List<XFile>> openFiles({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => [
    for (final name in ['notes.pdf', 'discard.pdf'])
      XFile.fromData(utf8.encode('PDF'), name: name, path: name),
  ];

  @override
  Future<XFile> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => XFile.fromData(
    _PickerApi._image,
    name: 'sticker.png',
    path: 'sticker.png',
  );
}

class _PickerApi {
  static const conversation = {
    'id': 'chat',
    'type': 'dm',
    'title': 'Picker chat',
    'member_count': 2,
  };

  final sent = <Map<String, dynamic>>[];
  final saved = <String>[];
  Map<String, dynamic>? sticker;
  String? recentSticker;

  void handle(RequestOptions request, RequestInterceptorHandler handler) {
    if (request.method == 'PUT') {
      switch (request.path) {
        case '/gifs/featured.gif':
          saved.add('featured.gif');
        case '/stickers/personal-sticker/recent':
          recentSticker = 'personal-sticker';
        case '/conversations/chat/read':
          break;
        default:
          fail('Unexpected PUT ${request.path}');
      }
      handler.resolve(Response<void>(requestOptions: request, statusCode: 204));
      return;
    }

    final data = switch ((request.method, request.path)) {
      ('GET', '/conversations') => [conversation],
      ('GET', '/conversations/chat') => conversation,
      ('GET', '/conversations/chat/messages') => sent,
      ('GET', '/conversations/chat/pinned') => <dynamic>[],
      ('GET', '/conversations/chat/review-state') => {'under_review': false},
      ('POST', '/conversations/chat/messages') => _send(
        request.data as Map<String, dynamic>,
      ),
      ('GET', '/gifs') => List<String>.of(saved),
      ('GET', '/gifs/featured') => ['featured.gif'],
      ('GET', '/stickers/favorites' || '/stickers/recents') => <dynamic>[],
      ('GET', '/stickers/packs') => [
        if (sticker != null)
          {
            'id': 'personal',
            'title': 'My stickers',
            'title_key': 'my_stickers',
            'stickers': [sticker],
          },
      ],
      ('POST', '/stickers/custom') => sticker = {
        'id': 'personal-sticker',
        'media_id': (request.data as Map)['media_id'],
      },
      ('GET', '/media/notes.pdf/metadata') => _file('notes.pdf'),
      ('GET', '/media/featured.gif/metadata') => {
        ..._file('featured.gif'),
        'kind': 'gif',
        'mime': 'image/gif',
      },
      ('GET', '/media/sticker.png/metadata') => {
        ..._file('sticker.png'),
        'kind': 'image',
        'mime': 'image/png',
      },
      ('GET', '/media/sticker.png') => _image,
      ('GET', '/media/featured.gif') => _gif,
      _ => fail('Unexpected ${request.method} ${request.path}'),
    };
    handler.resolve(
      Response<dynamic>(requestOptions: request, data: data, statusCode: 200),
    );
  }

  Map<String, dynamic> _send(Map<String, dynamic> payload) {
    final seq = sent.length + 1;
    final message = {
      ...payload,
      'id': 'message-$seq',
      'conversation_id': 'chat',
      'sender_id': ActiveAccountRepository.accountId,
      'seq': seq,
      'created_at': DateTime.utc(2026, 1, 2, 12, seq).toIso8601String(),
    };
    sent.add(message);
    return message;
  }

  static Map<String, dynamic> _file(String id) => {
    'id': id,
    'original_name': id,
    'kind': 'file',
    'mime': 'application/pdf',
  };

  static final _image = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jM9sAAAAASUVORK5CYII=',
  );
  static final _gif = base64Decode(
    'R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7',
  );
}

class _PickerMediaClient extends MediaClient {
  _PickerMediaClient(super.api);

  final uploads = <String>[];

  @override
  Future<MediaResource> upload(
    XFile file, {
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    uploads.add(file.name);
    return MediaResource.fromJson({
      ..._PickerApi._file(file.name),
      if (file.name.endsWith('.png')) ...{'kind': 'image', 'mime': 'image/png'},
    });
  }
}
