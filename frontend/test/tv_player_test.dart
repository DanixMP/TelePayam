import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_messenger/features/television/tv_player.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
// The test replaces the platform implementation used by video_player.
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _VideoPlatform extends VideoPlayerPlatform {
  Duration position = Duration.zero;
  int count = 0;

  @override
  Future<void> init() async {}

  @override
  Future<int> createWithOptions(VideoCreationOptions options) async => ++count;

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => Stream.value(
    VideoEvent(
      eventType: VideoEventType.initialized,
      duration: const Duration(minutes: 6),
      size: const Size(640, 360),
    ),
  );

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    this.position = position;
  }

  @override
  Future<Duration> getPosition(int playerId) async => position;
  @override
  Future<void> dispose(int playerId) async {}
  @override
  Future<void> play(int playerId) async {}
  @override
  Future<void> pause(int playerId) async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox();
}

void main() {
  testWidgets('archive seeks, retains position on renewal and returns to live', (
    tester,
  ) async {
    final original = VideoPlayerPlatform.instance;
    final platform = _VideoPlatform();
    VideoPlayerPlatform.instance = platform;
    addTearDown(() => VideoPlayerPlatform.instance = original);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    var archive = true;
    var ticket = 1;
    late StateSetter update;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fa'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return Center(
                child: SizedBox(
                  width: 288,
                  height: 162,
                  child: TvPlayer(
                    url: Uri.parse(
                      'https://example.test/${archive ? "vod/1/" : ""}master.m3u8?ticket=$ticket',
                    ),
                    loading: false,
                    canPlay: true,
                    fullscreen: true,
                    onFullscreen: () {},
                    onPlay: () {},
                    onError: () => fail('Playback error'),
                    onReturnLive: archive
                        ? () => setState(() => archive = false)
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('۱۰ ثانیه جلو'));
    await tester.pump();
    expect(platform.position, const Duration(seconds: 10));
    await tester.tap(find.byTooltip('۱۰ ثانیه عقب'));
    await tester.pump();
    expect(platform.position, Duration.zero);
    await tester.tap(find.byType(Slider));
    await tester.pump();
    expect(platform.position.inSeconds, closeTo(180, 2));
    update(() => ticket++);
    await tester.pumpAndSettle();
    expect(platform.count, 2);
    expect(platform.position.inSeconds, closeTo(180, 2));
    await tester.tap(find.text('بازگشت به پخش زنده'));
    await tester.pumpAndSettle();
    expect(find.byType(Slider), findsNothing);
    expect(find.byTooltip('۱۰ ثانیه جلو'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
