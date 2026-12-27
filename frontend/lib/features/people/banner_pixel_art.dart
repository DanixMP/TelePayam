import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A 32 by 8 palette grid that users can paint to build a custom banner.
///
/// The wire format is [length] lowercase hexadecimal characters, one palette
/// index per cell in row-major order. The backend mirrors these dimensions.
class BannerPixelArt {
  const BannerPixelArt._(this.cells);

  static const int columns = 32;
  static const int rows = 8;
  static const int length = columns * rows;

  static const List<Color> palette = [
    Color(0xFF1B1B2F), // 0 midnight (background)
    Color(0xFFF8F9FA), // 1 white
    Color(0xFFFF5C8A), // 2 pink
    Color(0xFFFF8A5C), // 3 coral
    Color(0xFFFFD166), // 4 amber
    Color(0xFF7AE582), // 5 mint
    Color(0xFF2EC4B6), // 6 teal
    Color(0xFF4CC9F0), // 7 sky
    Color(0xFF4361EE), // 8 royal blue
    Color(0xFF7B2CBF), // 9 purple
    Color(0xFFC77DFF), // 10 lavender
    Color(0xFFE63946), // 11 red
    Color(0xFFFFB703), // 12 gold
    Color(0xFF8D6E63), // 13 brown
    Color(0xFF495057), // 14 slate
    Color(0xFFADB5BD), // 15 gray
  ];

  final List<int> cells;

  factory BannerPixelArt.blank() =>
      BannerPixelArt._(List.unmodifiable(List.filled(length, 0)));

  /// A small pixel sunset used as the starting canvas for new artwork.
  factory BannerPixelArt.starter() {
    final cells = List<int>.filled(length, 0);
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < columns; col++) {
        var color = switch (row) {
          0 || 1 => 9,
          2 => 2,
          3 || 4 => 3,
          5 => 8,
          _ => 0,
        };
        // Stars in the upper sky.
        if (row == 1 && const {3, 7, 24, 28}.contains(col)) color = 15;
        if (row == 0 && const {5, 21}.contains(col)) color = 14;
        // Sun with a bright top and warm bottom.
        final dx = col - 15.5;
        final dy = row - 2.0;
        if (dx * dx + dy * dy <= 5.0) color = dy < 0 ? 12 : 4;
        // Reflections on the water line.
        if (row >= 5) {
          if (row == 5 && col >= 13 && col <= 18 && col.isEven) color = 4;
          if (row == 6 && (col == 14 || col == 17)) color = 4;
          if (row == 6 && (col == 15 || col == 16)) color = 3;
        }
        cells[row * columns + col] = color;
      }
    }
    return BannerPixelArt._(List.unmodifiable(cells));
  }

  static BannerPixelArt? tryParse(String? value) {
    if (value == null || value.length != length) return null;
    final cells = List<int>.filled(length, 0);
    for (var index = 0; index < length; index++) {
      final code = value.codeUnitAt(index);
      final digit = switch (code) {
        >= 0x30 && <= 0x39 => code - 0x30,
        >= 0x61 && <= 0x66 => code - 0x61 + 10,
        _ => -1,
      };
      if (digit < 0) return null;
      cells[index] = digit;
    }
    return BannerPixelArt._(List.unmodifiable(cells));
  }

  static String encode(List<int> cells) {
    assert(cells.length == length);
    return String.fromCharCodes(
      cells.map((cell) => cell < 10 ? 0x30 + cell : 0x61 + cell - 10),
    );
  }

  String toHex() => encode(cells);
}

class BannerPixelArtPainter extends CustomPainter {
  const BannerPixelArtPainter(
    this.cells, {
    this.showGrid = false,
    this.gridColor = const Color(0x33FFFFFF),
  });

  final List<int> cells;
  final bool showGrid;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / BannerPixelArt.columns;
    final cellHeight = size.height / BannerPixelArt.rows;
    final paint = Paint()..isAntiAlias = false;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var row = 0; row < BannerPixelArt.rows; row++) {
      for (var col = 0; col < BannerPixelArt.columns; col++) {
        paint.color =
            BannerPixelArt.palette[cells[row * BannerPixelArt.columns + col]];
        // Slight overlap hides anti-aliasing seams between fractional cells.
        canvas.drawRect(
          Rect.fromLTRB(
            col * cellWidth - 0.25,
            row * cellHeight - 0.25,
            (col + 1) * cellWidth + 0.25,
            (row + 1) * cellHeight + 0.25,
          ),
          paint,
        );
      }
    }
    if (showGrid) {
      final gridPaint = Paint()
        ..color = gridColor
        ..strokeWidth = 1;
      for (var col = 1; col < BannerPixelArt.columns; col++) {
        final x = col * cellWidth;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (var row = 1; row < BannerPixelArt.rows; row++) {
        final y = row * cellHeight;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BannerPixelArtPainter oldDelegate) =>
      showGrid != oldDelegate.showGrid ||
      gridColor != oldDelegate.gridColor ||
      !listEquals(cells, oldDelegate.cells);
}
