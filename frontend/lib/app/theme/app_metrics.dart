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
