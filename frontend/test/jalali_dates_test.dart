import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_messenger/core/widgets/jalali_date_picker.dart';
import 'package:university_messenger/features/services/domain/service_models.dart';
import 'package:university_messenger/features/services/presentation/service_widgets.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';

void main() {
  final fa = lookupAppLocalizations(const Locale('fa'));
  final en = lookupAppLocalizations(const Locale('en'));

  test('Nowruz and leap Esfand use the supplied local calendar day', () {
    expect(fa.jalaliDate(DateTime(2025, 3, 20, 23, 59)), '۳۰ اسفند ۱۴۰۳');
    expect(fa.jalaliDate(DateTime(2025, 3, 21)), '۱ فروردین ۱۴۰۴');
    expect(en.jalaliDate(DateTime.utc(2024, 3, 20)), '1 Farvardin 1403');
    expect(fa.jalaliMonth(DateTime(2025, 3, 21)), 'فروردین ۱۴۰۴');
    expect(jalaliMonthStart(DateTime(2025, 4, 1)), DateTime(2025, 3, 21));
    expect(jalaliMonthStart(DateTime(2025, 3, 20)), DateTime(2025, 2, 19));
  });

  test(
    'public birthdays use the next occurrence, not the placeholder year',
    () {
      final day = DateTime(2000, 3, 21);
      expect(
        nextBirthday(day, DateTime(2025, 3, 21, 12)),
        DateTime(2025, 3, 21),
      );
      expect(nextBirthday(day, DateTime(2025, 3, 22)), DateTime(2026, 3, 21));
      expect(
        nextBirthday(DateTime(2000, 2, 29), DateTime(2025)),
        DateTime(2028, 2, 29),
      );
    },
  );

  test('service date fields are localized without changing the payload', () {
    final service = ServiceType.fromJson({
      'required_fields': {
        'start': {'type': 'date'},
        'note': {'type': 'text'},
      },
    });
    final data = {'start': '2025-03-21', 'note': '2025-03-21'};
    final display = serviceDisplayData(fa, service, data);
    expect(display['start'], '۱ فروردین ۱۴۰۴');
    expect(display['note'], '2025-03-21');
    expect(data['start'], '2025-03-21');
  });

  testWidgets('compact picker restricts days and returns a Gregorian date', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(320, 640);
    addTearDown(tester.view.reset);
    DateTime? picked;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fa'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                picked = await showJalaliDatePicker(
                  context: context,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2025, 3, 22),
                  initialDate: DateTime(2025, 3, 20),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('۳۰ اسفند ۱۴۰۳'), findsOneWidget);
    await tester.tap(find.text('۱۴۰۳').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('۱۴۰۴').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('۲ فروردین ۱۴۰۴'), findsOneWidget);
    expect(
      tester.widget<TextButton>(find.widgetWithText(TextButton, '۳')).onPressed,
      isNull,
    );
    await tester.tap(find.text('۱'));
    await tester.pumpAndSettle();
    final material = MaterialLocalizations.of(
      tester.element(find.byType(AlertDialog)),
    );
    await tester.tap(find.text(material.okButtonLabel));
    await tester.pumpAndSettle();
    expect(picked, DateTime(2025, 3, 21));
  });
}
