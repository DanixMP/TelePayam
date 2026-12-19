import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:university_messenger/app/theme/app_font.dart';
import 'package:university_messenger/app/theme/chat_background.dart';
import 'package:university_messenger/app/theme/custom_theme.dart';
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
  fromSide('side'),
  pop('pop');

  const SendAnimationStyle(this.storedValue);

  final String storedValue;

  /// Also understands the `true`/`false` values of the first iteration.
  static SendAnimationStyle fromStored(String? value) => switch (value) {
    'button' || 'true' => fromButton,
    'bar' => fromBar,
    'side' => fromSide,
    'pop' => pop,
    _ => off,
  };
}

class SettingsController extends ChangeNotifier {
  SettingsController({required AppSettingsStore store}) : _store = store {
    _initialLoad = _load();
  }

  static const localeKey = 'settings.locale';
  static const textSizeKey = 'settings.text_size_percent';
  static const minTextSize = 85;
  static const maxTextSize = 130;
  static const defaultTextSize = 100;
  static const fontKey = 'settings.font';
  static const themeKey = 'settings.theme';
  static const paletteKey = 'settings.palette';
  static const chatBackgroundKey = 'settings.chat_background';
  static const introductionSeenKey = 'settings.introduction_seen';
  static const curvedNavigationKey = 'settings.experiments.curved_navigation';
  static const sendAnimationKey = 'settings.experiments.send_animation';
  static const sendAnimationSpeedKey =
      'settings.experiments.send_animation_speed';
  static const customThemeKey = 'settings.experiments.custom_theme';

  final AppSettingsStore _store;
  late final Future<void> _initialLoad;
  Future<void> _pendingWrite = Future.value();
  Locale _locale = const Locale('fa');
  int _textSize = defaultTextSize;
  AppFont _font = AppFont.vazirmatn;
  ThemeMode _themeMode = ThemeMode.system;
  ThemePreset _themePreset = ThemePreset.classic;
  ChatBackground _chatBackground = ChatBackground.plain;
  bool _curvedNavigation = false;
  SendAnimationStyle _sendAnimationStyle = SendAnimationStyle.off;
  double _sendAnimationSpeed = 1;
  CustomThemePalette? _customTheme;
  bool? _introductionSeen;
  bool _disposed = false;

  Locale get locale => _locale;
  int get textSizePercent => _textSize;
  AppFont get font => _font;
  ThemeMode get themeMode => _themeMode;
  ThemePreset get themePreset => _themePreset;
  Brightness? get effectiveFixedBrightness => _themePreset == ThemePreset.custom
      ? _customTheme?.brightness
      : _themePreset.fixedBrightness;
  ThemeMode get effectiveThemeMode => switch (effectiveFixedBrightness) {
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

  /// Experimental: the user-built theme palette, if one has been created.
  CustomThemePalette? get customTheme => _customTheme;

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
      font,
      textSize,
      curvedNavigation,
      sendAnimation,
      sendAnimationSpeed,
      customTheme,
    ) = await (
      _read(fontKey),
      _read(textSizeKey),
      _read(curvedNavigationKey),
      _read(sendAnimationKey),
      _read(sendAnimationSpeedKey),
      _read(customThemeKey),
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
    _font = AppFont.fromFamily(font);
    _textSize = (int.tryParse(textSize ?? '') ?? defaultTextSize).clamp(
      minTextSize,
      maxTextSize,
    );
    _curvedNavigation = curvedNavigation == 'true';
    _sendAnimationStyle = SendAnimationStyle.fromStored(sendAnimation);
    _sendAnimationSpeed =
        double.tryParse(sendAnimationSpeed ?? '')?.clamp(0.5, 2.0) ?? 1;
    _customTheme = CustomThemePalette.decode(customTheme);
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

  Future<void> setTextSizePercent(int percent) {
    final value = percent.clamp(minTextSize, maxTextSize);
    return _save(textSizeKey, value.toString(), () => _textSize = value);
  }

  Future<void> setFont(AppFont font) =>
      _save(fontKey, font.family, () => _font = font);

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

  /// Saves a complete custom palette and makes the custom theme active.
  Future<void> setCustomThemePalette(CustomThemePalette palette) => _saveAll(
    {customThemeKey: palette.encode(), paletteKey: ThemePreset.custom.name},
    () {
      _customTheme = palette;
      _themePreset = ThemePreset.custom;
    },
  );

  Future<void> resetCustomTheme() {
    final entries = {customThemeKey: ''};
    if (_themePreset == ThemePreset.custom) {
      entries[paletteKey] = ThemePreset.classic.name;
    }
    return _saveAll(entries, () {
      _customTheme = null;
      if (_themePreset == ThemePreset.custom) {
        _themePreset = ThemePreset.classic;
      }
    });
  }

  void markIntroductionSeen() {
    if (_disposed || _introductionSeen == true) return;
    // A slow or unavailable settings store should never delay sign-in.
    _introductionSeen = true;
    unawaited(_save(introductionSeenKey, 'true'));
    notifyListeners();
  }

  Future<void> _save(String key, String value, [VoidCallback? update]) =>
      _saveAll({key: value}, update);

  Future<void> _saveAll(Map<String, String> entries, [VoidCallback? update]) {
    final write = _pendingWrite.then((_) async {
      await _initialLoad;
      for (final entry in entries.entries) {
        await _store.write(entry.key, entry.value);
      }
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
