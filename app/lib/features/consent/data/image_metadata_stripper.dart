import 'dart:typed_data';

import 'package:image/image.dart' as img;

class ImageMetadataStripper {
  const ImageMetadataStripper();

  /// Re-encodes [bytes] into a fresh JPEG or PNG buffer so EXIF/XMP/IPTC
  /// metadata blocks are not carried over. Returns null if [bytes] cannot be
  /// decoded as a supported image.
  Uint8List? stripToJpeg(Uint8List bytes, {int quality = 85}) {
    if (bytes.isEmpty) return null;
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    decoded.exif.clear();
    return Uint8List.fromList(img.encodeJpg(decoded, quality: quality));
  }
}
