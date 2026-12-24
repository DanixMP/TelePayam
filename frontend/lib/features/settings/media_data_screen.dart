import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:shadcn_flutter/shadcn_flutter.dart' as shadcn;
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/widgets/app_icon.dart';
import 'package:university_messenger/core/widgets/app_icon_button.dart';
import 'package:university_messenger/core/widgets/inline_error.dart';
import 'package:university_messenger/core/widgets/island_app_bar.dart';
import 'package:university_messenger/features/settings/storage_stats.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

class MediaDataScreen extends ConsumerWidget {
  const MediaDataScreen({super.key});

  static const segment = 'media-data';
  static const path = '/settings/$segment';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final usage = ref.watch(storageStatsProvider);
    return Scaffold(
      appBar: IslandAppBar(
        title: Text(l10n.mediaAndData),
        actions: [
          AppIconButton(
            tooltip: l10n.refresh,
            icon: const AppIcon(Icons.refresh),
            onPressed: () => ref.invalidate(storageStatsProvider),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: usage.when(
              loading: () => const Center(
                child: shadcn.CircularProgressIndicator(),
              ),
              error: (_, _) => _ErrorView(
                onRetry: () => ref.invalidate(storageStatsProvider),
              ),
              data: (usage) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(storageStatsProvider);
                  await ref.read(storageStatsProvider.future);
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Text(
                      l10n.mediaAndDataDescription,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SummaryGrid(usage: usage),
                    const SizedBox(height: 16),
                    _StorageBreakdownCard(usage: usage),
                    const SizedBox(height: 16),
                    _SavedItemsCard(usage: usage),
                    const SizedBox(height: 16),
                    _DatabaseInfoCard(usage: usage),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InlineError(message: l10n.genericError),
            const SizedBox(height: 12),
            shadcn.OutlineButton(
              onPressed: onRetry,
              child: Text(l10n.retry),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  const _SummaryGrid({required this.usage});

  final StorageUsage usage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mediaCategories = const [
      StorageCategory.profileImages,
      StorageCategory.images,
      StorageCategory.videos,
      StorageCategory.audio,
      StorageCategory.documents,
    ];
    final mediaBytes = mediaCategories.fold(
      0,
      (total, category) => total + usage.usageOf(category).bytes,
    );
    final mediaCount = usage.countOf(mediaCategories);
    final messages = usage.usageOf(StorageCategory.messages);
    final chats = usage.usageOf(StorageCategory.chats);
    final metrics = [
      _SummaryMetric(
        icon: Icons.storage_rounded,
        label: l10n.totalStored,
        value: formatStorageBytes(l10n, usage.totalBytes),
        detail: formatItemCount(l10n, usage.totalCount),
      ),
      _SummaryMetric(
        icon: Icons.perm_media_outlined,
        label: l10n.media,
        value: formatStorageBytes(l10n, mediaBytes),
        detail: formatItemCount(l10n, mediaCount),
      ),
      _SummaryMetric(
        icon: Icons.chat_bubble_outline,
        label: l10n.chatMessages,
        value: formatCount(l10n, messages.count),
        detail: formatStorageBytes(l10n, messages.bytes),
      ),
      _SummaryMetric(
        icon: Icons.forum_outlined,
        label: l10n.chats,
        value: formatCount(l10n, chats.count),
        detail: formatStorageBytes(l10n, chats.bytes),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final columns = constraints.maxWidth >= 600 ? 4 : 2;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final metric in metrics)
              SizedBox(width: width, child: _SummaryCard(metric: metric)),
          ],
        );
      },
    );
  }
}

class _SummaryMetric {
  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.metric});

  final _SummaryMetric metric;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return shadcn.Card(
      theme: const shadcn.CardTheme(padding: EdgeInsets.all(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(metric.icon, size: AppIconSize.md, color: theme.colorScheme.primary),
          const SizedBox(height: 10),
          Text(
            metric.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(metric.value, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: 2),
          Text(
            metric.detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageBreakdownCard extends StatelessWidget {
  const _StorageBreakdownCard({required this.usage});

  final StorageUsage usage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final total = usage.totalBytes;
    final items = usage.categories.where((item) => item.bytes > 0).toList()
      ..sort((a, b) => b.bytes.compareTo(a.bytes));
    final slices = [
      for (final item in items)
        _ChartSlice(color: _colorFor(item.category), value: item.bytes),
    ];
    return shadcn.Card(
      theme: const shadcn.CardTheme(padding: EdgeInsets.all(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.storageBreakdown, style: theme.textTheme.titleMedium),
          const SizedBox(height: 14),
          if (total <= 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  l10n.storageEmpty,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 480;
                final chart = _DonutChart(
                  slices: slices,
                  total: total,
                  centerLabel: l10n.totalStored,
                  centerValue: formatStorageBytes(l10n, total),
                );
                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    for (final item in items)
                      _LegendRow(item: item, total: total),
                  ],
                );
                return wide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        spacing: 24,
                        children: [
                          chart,
                          Expanded(child: legend),
                        ],
                      )
                    : Column(
                        spacing: 18,
                        children: [chart, legend],
                      );
              },
            ),
        ],
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({required this.item, required this.total});

  final StorageCategoryUsage item;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final percent = NumberFormat.percentPattern(
      l10n.localeName,
    ).format(total == 0 ? 0 : item.bytes / total);
    return Row(
      children: [
        _ColorDot(color: _colorFor(item.category)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _categoryLabel(l10n, item.category),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                formatItemCount(l10n, item.count),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatStorageBytes(l10n, item.bytes),
              style: theme.textTheme.labelMedium,
            ),
            Text(
              percent,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SavedItemsCard extends StatelessWidget {
  const _SavedItemsCard({required this.usage});

  final StorageUsage usage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final items = usage.categories.where((item) => item.count > 0).toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    final maxCount = items.isEmpty ? 0 : items.first.count;
    return shadcn.Card(
      theme: const shadcn.CardTheme(padding: EdgeInsets.all(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.storageSavedItems, style: theme.textTheme.titleMedium),
          const SizedBox(height: 14),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  l10n.storageEmpty,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            )
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _SavedItemBar(item: item, maxCount: maxCount),
              ),
        ],
      ),
    );
  }
}

class _SavedItemBar extends StatelessWidget {
  const _SavedItemBar({required this.item, required this.maxCount});

  final StorageCategoryUsage item;
  final int maxCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final color = _colorFor(item.category);
    final fraction = maxCount == 0 ? 0.0 : item.count / maxCount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppIcon(
              _categoryIcon(item.category),
              size: AppIconSize.sm,
              color: color,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                _categoryLabel(l10n, item.category),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              formatItemCount(l10n, item.count),
              style: theme.textTheme.labelMedium,
            ),
          ],
        ),
        const SizedBox(height: 6),
        _StorageBar(fraction: fraction, color: color),
        const SizedBox(height: 4),
        Text(
          formatStorageBytes(l10n, item.bytes),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _DatabaseInfoCard extends StatelessWidget {
  const _DatabaseInfoCard({required this.usage});

  final StorageUsage usage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final fileBytes = usage.databaseFileBytes;
    return shadcn.Card(
      theme: const shadcn.CardTheme(padding: EdgeInsets.all(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (fileBytes != null) ...[
            Row(
              children: [
                const AppIcon(
                  Icons.storage_rounded,
                  size: AppIconSize.md,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.databaseFileSize,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                Text(
                  formatStorageBytes(l10n, fileBytes),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            const shadcn.Divider(),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                Icons.info_outline_rounded,
                size: AppIconSize.sm,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.storageLocalNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartSlice {
  const _ChartSlice({required this.color, required this.value});

  final Color color;
  final int value;
}

class _DonutChart extends StatelessWidget {
  const _DonutChart({
    required this.slices,
    required this.total,
    required this.centerLabel,
    required this.centerValue,
  });

  final List<_ChartSlice> slices;
  final int total;
  final String centerLabel;
  final String centerValue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return SizedBox.square(
      dimension: 176,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          painter: _DonutPainter(
            slices: slices,
            total: total,
            progress: progress,
            trackColor: theme.colorScheme.surfaceContainerHighest,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      centerValue,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    centerLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.total,
    required this.progress,
    required this.trackColor,
  });

  final List<_ChartSlice> slices;
  final int total;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.shortestSide * 0.15;
    final rect = (Offset.zero & size).deflate(strokeWidth / 2 + 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor;
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (total <= 0 || progress <= 0 || slices.isEmpty) return;

    final active = slices.where((slice) => slice.value > 0).toList();
    if (active.isEmpty) return;
    final gap = active.length > 1 ? 0.045 : 0.0;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = active.length > 1 ? StrokeCap.butt : StrokeCap.round;
    var start = -math.pi / 2;
    final totalSweep = math.pi * 2 * progress;
    for (final slice in active) {
      final sweep = slice.value / total * totalSweep;
      final paintedSweep = sweep - gap;
      if (paintedSweep > 0) {
        paint.color = slice.color;
        canvas.drawArc(rect, start + gap / 2, paintedSweep, false, paint);
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    if (oldDelegate.progress != progress ||
        oldDelegate.total != total ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.slices.length != slices.length) {
      return true;
    }
    for (var index = 0; index < slices.length; index++) {
      final next = slices[index];
      final previous = oldDelegate.slices[index];
      if (next.color != previous.color || next.value != previous.value) {
        return true;
      }
    }
    return false;
  }
}

class _StorageBar extends StatelessWidget {
  const _StorageBar({required this.fraction, required this.color});

  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final target = fraction.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 10,
        child: ColoredBox(
          color: theme.colorScheme.surfaceContainerHighest,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: target),
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Align(
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: value,
                heightFactor: 1,
                child: ColoredBox(color: color),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

const _storageColors = <Color>[
  Color(0xFF5B7CFA),
  Color(0xFF14B8A6),
  Color(0xFFF59E0B),
  Color(0xFFEC6A8E),
  Color(0xFF8B7CF6),
  Color(0xFF22C55E),
  Color(0xFF0EA5E9),
  Color(0xFFD946EF),
  Color(0xFF94A3B8),
];

Color _colorFor(StorageCategory category) =>
    _storageColors[category.index % _storageColors.length];

String _categoryLabel(AppLocalizations l10n, StorageCategory category) =>
    switch (category) {
      StorageCategory.profileImages => l10n.profileImages,
      StorageCategory.images => l10n.sharedTabPhotos,
      StorageCategory.videos => l10n.sharedTabVideos,
      StorageCategory.audio => l10n.audio,
      StorageCategory.documents => l10n.sharedTabFiles,
      StorageCategory.messages => l10n.chatMessages,
      StorageCategory.chats => l10n.chats,
      StorageCategory.profiles => l10n.profilesData,
      StorageCategory.otherData => l10n.otherData,
    };

IconData _categoryIcon(StorageCategory category) => switch (category) {
  StorageCategory.profileImages => Icons.account_circle_outlined,
  StorageCategory.images => Icons.image_outlined,
  StorageCategory.videos => Icons.play_circle_outline_rounded,
  StorageCategory.audio => Icons.graphic_eq_rounded,
  StorageCategory.documents => Icons.insert_drive_file_outlined,
  StorageCategory.messages => Icons.chat_bubble_outline,
  StorageCategory.chats => Icons.forum_outlined,
  StorageCategory.profiles => Icons.person_outline,
  StorageCategory.otherData => Icons.widgets_outlined,
};

String formatCount(AppLocalizations l10n, int value) =>
    NumberFormat.decimalPattern(l10n.localeName).format(value);

String formatItemCount(AppLocalizations l10n, int count) =>
    l10n.storageItemCount(count);

String formatStorageBytes(AppLocalizations l10n, int bytes) {
  final whole = NumberFormat.decimalPattern(l10n.localeName);
  if (bytes < 1024) return l10n.mediaBytes(whole.format(bytes));
  final decimal = NumberFormat.decimalPatternDigits(
    locale: l10n.localeName,
    decimalDigits: 1,
  );
  if (bytes < 1024 * 1024) {
    return l10n.mediaKilobytes(decimal.format(bytes / 1024));
  }
  if (bytes < 1024 * 1024 * 1024) {
    return l10n.mediaMegabytes(decimal.format(bytes / (1024 * 1024)));
  }
  return l10n.mediaGigabytes(decimal.format(bytes / (1024 * 1024 * 1024)));
}
