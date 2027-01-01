import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:nexlens/features/consent/data/image_metadata_stripper.dart';

void main() {
  const stripper = ImageMetadataStripper();

  test('returns null for empty or invalid bytes', () {
    expect(stripper.stripToJpeg(Uint8List(0)), isNull);
    expect(stripper.stripToJpeg(Uint8List.fromList([1, 2, 3, 4])), isNull);
  });

  test('re-encodes decoded image into JPEG bytes', () {
    final image = img.Image(width: 8, height: 8);
    img.fill(image, color: img.ColorRgb8(120, 180, 220));
    final sourceJpg = Uint8List.fromList(img.encodeJpg(image));

    final stripped = stripper.stripToJpeg(sourceJpg);
    expect(stripped, isNotNull);
    expect(stripped!.length, greaterThan(2));
    expect(stripped[0], 0xFF);
    expect(stripped[1], 0xD8);
  });
}
