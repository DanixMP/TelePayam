import 'package:flutter/material.dart';
import 'package:university_messenger/app/theme/app_metrics.dart';
import 'package:university_messenger/core/media/media_thumbnail.dart';
import 'package:university_messenger/core/storage/media_cache.dart';
import 'package:university_messenger/features/people/banner_pixel_art.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';
import 'package:university_messenger/l10n/localization_extensions.dart';

enum BannerPreset {
  blueHour(
    'blue_hour',
    Color(0xFF203B66),
    Color(0xFF4C76A4),
    Color(0xFF9CB5CC),
  ),
  nightStudy(
    'night_study',
    Color(0xFF292743),
    Color(0xFF51486B),
    Color(0xFF96889B),
  ),
  terracotta(
    'terracotta',
    Color(0xFF754437),
    Color(0xFFBC7963),
    Color(0xFFE3BA9F),
  ),
  garden('garden', Color(0xFF2B4E48), Color(0xFF668778), Color(0xFFB7C3A1)),
  paper('paper', Color(0xFFC6B596), Color(0xFFE0CFAD), Color(0xFFF1E9D8)),
  sunset('sunset', Color(0xFF7A2E4D), Color(0xFFD95D6A), Color(0xFFF6AE7A)),
  ocean('ocean', Color(0xFF123B52), Color(0xFF2E7D9A), Color(0xFF7BC8D9)),
  lavender('lavender', Color(0xFF4A3F78), Color(0xFF8E7CC3), Color(0xFFD8CCF0));

  const BannerPreset(this.id, this.base, this.band, this.edge);

  final String id;
  final Color base;
  final Color band;
  final Color edge;

  static BannerPreset? fromId(String? id) =>
      values.where((preset) => preset.id == id).firstOrNull;

  String label(AppLocalizations l10n) => switch (this) {
    blueHour => l10n.bannerBlueHour,
    nightStudy => l10n.bannerNightStudy,
    terracotta => l10n.bannerTerracotta,
    garden => l10n.bannerGarden,
    paper => l10n.bannerPaper,
    sunset => l10n.bannerSunset,
    ocean => l10n.bannerOcean,
    lavender => l10n.bannerLavender,
  };
}

class ProfileBanner extends StatelessWidget {
  const ProfileBanner({this.mediaId, this.preset, this.pixels, super.key});

  final String? mediaId;
  final BannerPreset? preset;
  final String? pixels;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final art = BannerPixelArt.tryParse(pixels);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.surface),
      child: ColoredBox(
        color: colors.surfaceContainerHighest,
        child: SizedBox.expand(
          child: switch ((mediaId, preset, art)) {
            (final id?, _, _) => MediaThumbnail(
              id,
              label: context.l10n.profileBanner,
              cacheCategory: MediaCacheKinds.profile,
            ),
            (_, final style?, _) => CustomPaint(painter: _BannerBands(style)),
            (_, _, final art?) => CustomPaint(
              painter: BannerPixelArtPainter(art.cells),
            ),
            _ => null,
          },
        ),
      ),
    );
  }
}

class _BannerBands extends CustomPainter {
  const _BannerBands(this.preset);

  final BannerPreset preset;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = preset.base;
    canvas.drawRect(Offset.zero & size, paint);
    // Two broad strokes like the edges of layered notebook covers.
    paint.color = preset.band;
    canvas.drawOval(
      Rect.fromLTWH(
        -size.width * .24,
        size.height * .22,
        size.width * 1.6,
        size.height * 2,
      ),
      paint,
    );
    paint.color = preset.edge;
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * .46,
        size.height * .12,
        size.width * 1.24,
        size.height * 2.6,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BannerBands oldDelegate) => preset != oldDelegate.preset;
}
