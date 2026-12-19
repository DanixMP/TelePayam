import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every mapped app icon has a bundled broken-line SVG', () async {
    expect(swmIconNames[Icons.bookmark_outline], 'bookmark');
    expect(swmIconNames[Icons.content_copy_rounded], 'copy');
    final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = assets.listAssets().toSet();
    for (final name in swmIconNames.values.toSet()) {
      expect(paths, contains('assets/icons/swm/broken/$name.svg'));
    }
    expect(
      swmIconNames[Icons.done_all_rounded],
      isNot(swmIconNames[Icons.done_rounded]),
    );
  });

  testWidgets('home menu uses one icon style for both icon libraries', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Row(
          children: [
            AppIcon(Icons.account_circle_outlined),
            AppIcon(Icons.call_outlined),
            AppIcon(Icons.settings_outlined),
            AppIcon(shadcn.LucideIcons.palette),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final icons = tester.widgetList<SwmIcon>(find.byType(SwmIcon));
    expect(icons.map((icon) => icon.name), [
      'user-1',
      'phone',
      'settings',
      'palette',
    ]);
    expect(icons.map((icon) => icon.style), everyElement(SwmIconStyle.broken));
  });
}
