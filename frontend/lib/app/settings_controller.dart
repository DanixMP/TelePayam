import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/theme_preset.dart';
import 'package:university_messenger/l10n/generated/app_localizations.dart';

abstract interface class AppSettingsStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecureAppSettingsStore implements AppSettingsStore {
  SecureAppSettingsStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
}

class MemoryAppSettingsStore implements AppSettingsStore {
  MemoryAppSettingsStore([Map<String, String>? values])
    : _values = {...?values};

  final Map<String, String> _values;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;
}

/// Experimental message-send animation variants.
enum SendAnimationStyle {
  off('off'),
  fromButton('button'),
  fromBar('bar'),
  fromSide('side');

  const SendAnimationStyle(this.storedValue);

  final String storedValue;

  /// Also understands the `true`/`false` values of the first iteration.
  static SendAnimationStyle fromStored(String? value) => switch (value) {
    'button' || 'true' => fromButton,
    'bar' => fromBar,
    'side' => fromSide,
    _ => off,
  };
}

class SettingsController extends ChangeNotifier {
  SettingsController({required AppSettingsStore store}) : _store = store {
    _initialLoad = _load();
  }

  static const localeKey = 'settings.locale';
  static const themeKey = 'settings.theme';
  static const paletteKey = 'settings.palette';
  static const chatBackgroundKey = 'settings.chat_background';
  static const introductionSeenKey = 'settings.introduction_seen';
  static const curvedNavigationKey = 'settings.experiments.curved_navigation';
  static const sendAnimationKey = 'settings.experiments.send_animation';
  static const sendAnimationSpeedKey =
      'settings.experiments.send_animation_speed';
  static const uiPrimaryColorKey = 'settings.experiments.ui_primary_color';
  static const uiAccentColorKey = 'settings.experiments.ui_accent_color';

  final AppSettingsStore _store;
  late final Future<void> _initialLoad;
  Future<void> _pendingWrite = Future.value();
  Locale _locale = const Locale('fa');
  ThemeMode _themeMode = ThemeMode.system;
  ThemePreset _themePreset = ThemePreset.classic;
  ChatBackground _chatBackground = ChatBackground.plain;
  bool _curvedNavigation = false;
  SendAnimationStyle _sendAnimationStyle = SendAnimationStyle.off;
  double _sendAnimationSpeed = 1;
  Color? _uiPrimaryColor;
  Color? _uiAccentColor;
  bool? _introductionSeen;
  bool _disposed = false;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  ThemePreset get themePreset => _themePreset;
  ThemeMode get effectiveThemeMode => switch (themePreset.fixedBrightness) {
    Brightness.dark => ThemeMode.dark,
    Brightness.light => ThemeMode.light,
    null => themeMode,
  };
  ChatBackground get chatBackground => _chatBackground;

  /// Experimental: replaces the default navigation island with a curved bar.
  bool get curvedNavigation => _curvedNavigation;

  /// Experimental: animates a bubble from the composer to the message list.
  bool get sendAnimation => _sendAnimationStyle != SendAnimationStyle.off;

  /// Experimental: which send animation to play.
  SendAnimationStyle get sendAnimationStyle => _sendAnimationStyle;

  /// Experimental: send animation speed multiplier (0.5x to 2x).
  double get sendAnimationSpeed => _sendAnimationSpeed;

  /// Experimental: overrides for the theme's primary and accent colors.
  Color? get uiPrimaryColor => _uiPrimaryColor;
  Color? get uiAccentColor => _uiAccentColor;

  /// Null until the stored preference has been loaded.
  bool? get introductionSeen => _introductionSeen;

  Future<void> _load() async {
    final (locale, theme, palette, chatBackground, introductionSeen) = await (
      _read(localeKey),
      _read(themeKey),
      _read(paletteKey),
      _read(chatBackgroundKey),
      _read(introductionSeenKey),
    ).wait;
    final (
      curvedNavigation,
      sendAnimation,
      sendAnimationSpeed,
      uiPrimaryColor,
      uiAccentColor,
    ) = await (
      _read(curvedNavigationKey),
      _read(sendAnimationKey),
      _read(sendAnimationSpeedKey),
      _read(uiPrimaryColorKey),
      _read(uiAccentColorKey),
    ).wait;
    if (_disposed) return;
    _locale = AppLocalizations.supportedLocales.firstWhere(
      (supported) => supported.languageCode == locale,
      orElse: () => _locale,
    );
    _themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == theme,
      orElse: () => ThemeMode.system,
    );
    _themePreset = ThemePreset.values.firstWhere(
      (preset) => preset.name == palette,
      orElse: () => ThemePreset.classic,
    );
    _chatBackground = ChatBackground.values.firstWhere(
      (background) => background.name == chatBackground,
      orElse: () => ChatBackground.plain,
    );
    _introductionSeen ??= introductionSeen == 'true';
    _curvedNavigation = curvedNavigation == 'true';
    _sendAnimationStyle = SendAnimationStyle.fromStored(sendAnimation);
    _sendAnimationSpeed =
        double.tryParse(sendAnimationSpeed ?? '')?.clamp(0.5, 2.0) ?? 1;
    _uiPrimaryColor = _colorFromStored(uiPrimaryColor);
    _uiAccentColor = _colorFromStored(uiAccentColor);
    notifyListeners();
  }

  Future<String?> _read(String key) async {
    try {
      return await _store.read(key);
    } catch (_) {
      return null;
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (!AppLocalizations.supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale', 'Unsupported locale');
    }
    await _save(localeKey, locale.languageCode, () => _locale = locale);
  }

  Future<void> setThemeMode(ThemeMode mode) =>
      _save(themeKey, mode.name, () => _themeMode = mode);

  Future<void> setThemePreset(ThemePreset preset) =>
      _save(paletteKey, preset.name, () => _themePreset = preset);

  Future<void> setChatBackground(ChatBackground background) => _save(
    chatBackgroundKey,
    background.name,
    () => _chatBackground = background,
  );

  Future<void> setCurvedNavigation(bool enabled) => _save(
    curvedNavigationKey,
    enabled ? 'true' : 'false',
    () => _curvedNavigation = enabled,
  );

  Future<void> setSendAnimationStyle(SendAnimationStyle style) => _save(
    sendAnimationKey,
    style.storedValue,
    () => _sendAnimationStyle = style,
  );

  Future<void> setSendAnimationSpeed(double speed) {
    final clamped = speed.clamp(0.5, 2.0).toDouble();
    return _save(
      sendAnimationSpeedKey,
      clamped.toStringAsFixed(2),
      () => _sendAnimationSpeed = clamped,
    );
  }

  Future<void> setUiPrimaryColor(Color? color) => _save(
    uiPrimaryColorKey,
    color == null ? '' : _colorToStored(color),
    () => _uiPrimaryColor = color,
  );

  Future<void> setUiAccentColor(Color? color) => _save(
    uiAccentColorKey,
    color == null ? '' : _colorToStored(color),
    () => _uiAccentColor = color,
  );

  static String _colorToStored(Color color) =>
      color.toARGB32().toRadixString(16).padLeft(8, '0');

  static Color? _colorFromStored(String? value) {
    final parsed = int.tryParse(value?.trim() ?? '', radix: 16);
    return parsed == null ? null : Color(parsed);
  }

  void markIntroductionSeen() {
    if (_disposed || _introductionSeen == true) return;
    // A slow or unavailable settings store should never delay sign-in.
    _introductionSeen = true;
    unawaited(_save(introductionSeenKey, 'true'));
    notifyListeners();
  }

  Future<void> _save(String key, String value, [VoidCallback? update]) {
    final write = _pendingWrite.then((_) async {
      await _initialLoad;
      await _store.write(key, value);
      if (_disposed || update == null) return;
      update();
      notifyListeners();
    });
    _pendingWrite = write.catchError((Object _) {});
    return write;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
