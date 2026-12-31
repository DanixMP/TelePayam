import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/swm_icon.dart';
import 'package:university_messenger/l10n/jalali_dates.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class TvProgramme {
  const TvProgramme(this.title, this.start, this.duration);

  factory TvProgramme.fromJson(Map<String, dynamic> data) => TvProgramme(
    data['title'] as String,
    DateTime.fromMillisecondsSinceEpoch(
      ((data['startedAt'] ?? data['startsAt']) as num).round(),
    ),
    Duration(milliseconds: ((data['duration'] as num) * 1000).round()),
  );

  final String title;
  final DateTime start;
  final Duration duration;

  String label(BuildContext context) => switch (title) {
    'testsrc2' => context.l10n.tvTestPattern,
    'smptebars' => context.l10n.tvColourBars,
    _ => title,
  };

  String time(BuildContext context, DateTime value) {
    if (duration < const Duration(minutes: 1)) {
      return DateFormat.Hms(context.l10n.localeName).format(value);
    }
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(value),
      alwaysUse24HourFormat: true,
    );
  }
}

class TvProgramming {
  const TvProgramming(this.current, this.upcoming, this.clockOffset);

  factory TvProgramming.fromJson(Map<String, dynamic> data) {
    final now = data['current'] as Map<String, dynamic>?;
    final current = now == null ? null : TvProgramme.fromJson(now);
    final elapsed = Duration(
      milliseconds: ((now?['elapsed'] as num? ?? 0) * 1000).round(),
    );
    final upcoming = (data['upcoming'] as List)
        .take(3)
        .map((item) => TvProgramme.fromJson(item as Map<String, dynamic>))
        .toList();
    return TvProgramming(
      current,
      upcoming,
      current == null
          ? Duration.zero
          : current.start.add(elapsed).difference(DateTime.now()),
    );
  }

  final TvProgramme? current;
  final List<TvProgramme> upcoming;
  final Duration clockOffset;

  DateTime get now => DateTime.now().add(clockOffset);
}

class TvOnAir extends StatefulWidget {
  const TvOnAir({required this.programming, super.key});
  final TvProgramming programming;

  @override
  State<TvOnAir> createState() => _TvOnAirState();
}

class _TvOnAirState extends State<TvOnAir> {
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final programme = widget.programming.current!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final elapsed = widget.programming.now.difference(programme.start);
    final progress = programme.duration.inMilliseconds > 0
        ? (elapsed.inMilliseconds / programme.duration.inMilliseconds).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final end = programme.start.add(programme.duration);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                context.l10n.tvNow,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          programme.label(context),
          style: theme.textTheme.titleLarge,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.md),
        LinearProgressIndicator(
          value: progress,
          minHeight: 4,
          borderRadius: BorderRadius.circular(4),
          backgroundColor: colors.surfaceContainerHigh,
        ),
        const SizedBox(height: AppSpacing.xs),
        DefaultTextStyle(
          style: theme.textTheme.bodySmall!.copyWith(
            color: colors.onSurfaceVariant,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(programme.time(context, programme.start)),
              Text(programme.time(context, end)),
            ],
          ),
        ),
      ],
    );
  }
}

class TvUpcoming extends StatelessWidget {
  const TvUpcoming({required this.programmes, super.key});
  final List<TvProgramme> programmes;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.tvUpcoming,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: BorderRadius.circular(AppRadius.surface),
          ),
          child: Column(
            children: [
              for (final programme in programmes) ...[
                if (programme != programmes.first)
                  Divider(
                    height: 1,
                    indent: AppSpacing.lg,
                    endIndent: AppSpacing.lg,
                    color: colors.outlineVariant,
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      SwmIcon(
                        'clock',
                        color: colors.primary,
                        size: AppIconSize.md,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          programme.label(context),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        DateUtils.isSameDay(programme.start, DateTime.now())
                            ? programme.time(context, programme.start)
                            : '${context.l10n.jalaliDate(programme.start, showYear: false)}\n${programme.time(context, programme.start)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
