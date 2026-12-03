import 'package:flutter/material.dart';

enum ThemePreset {
  classic,
  oledDark,
  oledLight,
  grayTones,
  crimsonRose,
  autumn,
  spring,
  summer;

  Brightness? get fixedBrightness => switch (this) {
    oledDark => Brightness.dark,
    oledLight => Brightness.light,
    _ => null,
  };
}
