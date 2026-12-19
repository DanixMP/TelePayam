import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

/// The UI operates in Solar Hijri dates, but callers receive a local date
/// suitable for the existing ISO date-only API.
Future<DateTime?> showJalaliDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  final first = jalaliDay(firstDate);
  final last = jalaliDay(lastDate);
  assert(first <= last);
  final initial = jalaliDay(initialDate);
  var selected = initial < first
      ? first
      : initial > last
      ? last
      : initial;
  return showDialog<DateTime>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final l10n = context.l10n;
        final material = MaterialLocalizations.of(context);
        final start = selected.withDay(1);
        final offset = start.weekDay - 1;
        final firstMonth = selected.year == first.year ? first.month : 1;
        final lastMonth = selected.year == last.year ? last.month : 12;

        void changeMonth(int year, int month) {
          final target = Jalali(year, month);
          final day = selected.day.clamp(1, target.monthLength);
          final date = target.withDay(day);
          update(() {
            selected = date < first
                ? first
                : date > last
                ? last
                : date;
          });
        }

        return AlertDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 24,
          ),
          contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          scrollable: true,
          title: Text(l10n.jalaliDate(selected.toDateTime())),
          content: SizedBox(
            width: 336,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    DropdownButton<int>(
                      value: selected.month,
                      items: [
                        for (var m = firstMonth; m <= lastMonth; m++)
                          DropdownMenuItem(
                            value: m,
                            child: Text(
                              l10n.monthName(Jalali(selected.year, m)),
                            ),
                          ),
                      ],
                      onChanged: (m) {
                        if (m != null) changeMonth(selected.year, m);
                      },
                    ),
                    DropdownButton<int>(
                      value: selected.year,
                      items: [
                        for (var y = last.year; y >= first.year; y--)
                          DropdownMenuItem(
                            value: y,
                            child: Text(l10n.calendarNumber(y)),
                          ),
                      ],
                      onChanged: (y) {
                        if (y != null) changeMonth(y, selected.month);
                      },
                    ),
                  ],
                ),
                Table(
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: [
                    TableRow(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Center(
                            child: Text(material.narrowWeekdays[(i + 6) % 7]),
                          ),
                      ],
                    ),
                    for (
                      var row = 0;
                      row < offset + start.monthLength;
                      row += 7
                    )
                      TableRow(
                        children: [
                          for (var i = row; i < row + 7; i++)
                            if (i < offset || i >= offset + start.monthLength)
                              const SizedBox.shrink()
                            else
                              _DayButton(
                                date: start.withDay(i - offset + 1),
                                first: first,
                                last: last,
                                selected: selected,
                                onSelect: (date) =>
                                    update(() => selected = date),
                              ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(material.cancelButtonLabel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, selected.toDateTime()),
              child: Text(material.okButtonLabel),
            ),
          ],
        );
      },
    ),
  );
}

class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.date,
    required this.first,
    required this.last,
    required this.selected,
    required this.onSelect,
  });

  final Jalali date;
  final Jalali first;
  final Jalali last;
  final Jalali selected;
  final ValueChanged<Jalali> onSelect;

  @override
  Widget build(BuildContext context) {
    final active = selected == date;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: active,
      child: TextButton(
        style: TextButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: const CircleBorder(),
          foregroundColor: active ? colors.onPrimary : null,
          backgroundColor: active ? colors.primary : null,
        ),
        onPressed: date < first || date > last ? null : () => onSelect(date),
        child: Text(context.l10n.calendarNumber(date.day)),
      ),
    );
  }
}
