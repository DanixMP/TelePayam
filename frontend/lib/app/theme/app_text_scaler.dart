import 'package:flutter/widgets.dart';

/// Adjust the device's scaled size, including nonlinear accessibility scaling.
class AppTextScaler extends TextScaler {
  const AppTextScaler(this.device, this.factor);

  final TextScaler device;
  final double factor;

  @override
  double scale(double fontSize) => device.scale(fontSize) * factor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is AppTextScaler &&
      other.device == device &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(device, factor);
}
