/// Single source of truth for corner radii, spacing and control heights.
/// Values follow Telegram's rhythm: 16dp page gutters, 12dp controls,
/// 48dp touch targets and 18dp message bubbles.
class AppRadius {
  const AppRadius._();

  /// Buttons, text fields, list tiles and other interactive controls.
  static const double control = 12;

  /// Cards, sheets, dialogs and grouped surfaces.
  static const double surface = 16;

  /// Message bubbles (the tail corner uses [bubbleTail]).
  static const double bubble = 18;
  static const double bubbleTail = 4;
}

class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;

  /// Horizontal gutter of every page.
  static const double page = 16;
}

class AppSizes {
  const AppSizes._();

  /// Height of every full-width action button.
  static const double button = 48;
}

/// Icon sizes used across the app. Keep iconography on this small scale so
/// controls stay visually consistent instead of drifting to ad-hoc sizes.
class AppIconSize {
  const AppIconSize._();

  /// Delivery ticks, selection marks and other micro status glyphs.
  static const double xs = 14;

  /// Compact inline badges, chips and metadata glyphs.
  static const double sm = 16;

  /// Row leading/trailing icons, menu entries, form adornments and standard
  /// button glyphs.
  static const double md = 20;

  /// Default size: app-bar actions, navigation, icon buttons and the composer.
  static const double lg = 24;

  /// Large controls and illustrated stage tiles.
  static const double xl = 32;

  /// Avatar fallbacks and media overlay glyphs.
  static const double xxl = 40;

  /// Empty states, status screens and other hero glyphs.
  static const double display = 56;
}

/// The text sizes used outside the theme's own styles.
abstract final class AppTextSize {
  static const double caption = 11;
  static const double small = 13;
  static const double body = 16;
}
