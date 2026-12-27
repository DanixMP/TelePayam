import 'package:flutter_test/flutter_test.dart';
import 'package:university_messenger/features/people/banner_pixel_art.dart';

void main() {
  test('round-trips valid 32 by 8 pixel art', () {
    final encoded = '0123456789abcdef' * 16;
    final art = BannerPixelArt.tryParse(encoded);
    expect(art, isNotNull);
    expect(art!.cells, hasLength(BannerPixelArt.length));
    expect(art.cells.first, 0);
    expect(art.cells.last, 15);
    expect(art.toHex(), encoded);
  });

  test('rejects malformed pixel data', () {
    for (final value in [null, '', 'abc', 'g' * 256, 'A' * 256]) {
      expect(BannerPixelArt.tryParse(value), isNull);
    }
  });

  test(
    'starter and blank canvases encode to valid lengths and palette indices',
    () {
      for (final art in [BannerPixelArt.blank(), BannerPixelArt.starter()]) {
        expect(art.cells, hasLength(BannerPixelArt.length));
        expect(art.cells.every((cell) => cell >= 0 && cell < 16), isTrue);
        expect(BannerPixelArt.tryParse(art.toHex())?.cells, art.cells);
      }
    },
  );
}
