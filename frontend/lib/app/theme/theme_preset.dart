import 'package:flutter/material.dart';

enum ThemePreset {
  classic,
  iris,
  telegramLight,
  telegramDark,
  oledDark,
  oledLight,
  grayTones,
  crimsonRose,
  autumn,
  spring,
  summer,
  custom;

  Brightness? get fixedBrightness => switch (this) {
    oledDark => Brightness.dark,
    oledLight => Brightness.light,
    telegramLight => Brightness.light,
    telegramDark => Brightness.dark,
    _ => null,
  };
}
