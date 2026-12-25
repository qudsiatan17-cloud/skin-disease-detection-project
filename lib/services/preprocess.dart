import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Model input size (verified from the TFLite model: [1, 224, 224, 3]).
const int kInputSize = 224;

/// Runs preprocessing on a background isolate so the UI does not freeze
/// while a large camera photo is decoded.
Future<Float32List> preprocessInBackground(Uint8List bytes) {
  return Isolate.run(() => preprocessImageBytes(bytes));
}

/// Reproduces the Colab training pipeline exactly:
///
///   image = tf.io.decode_image(file, channels=3)   -> RGB, 0..255
///   image = tf.image.resize(image, [224, 224])      -> bilinear, float32
///   (NO division by 255 — EfficientNetB0 normalises internally)
///
/// Returns a flat Float32List of length 224*224*3 in HWC / RGB order.
Float32List preprocessImageBytes(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const FormatException('Could not decode the selected image.');
  }

  // Force 8-bit RGB (drops alpha, expands grayscale/palette), like channels=3.
  final rgb = decoded.convert(format: img.Format.uint8, numChannels: 3);
  final src = rgb.getBytes(order: img.ChannelOrder.rgb);

  return resizeBilinearLikeTf(
    src,
    rgb.width,
    rgb.height,
    kInputSize,
    kInputSize,
  );
}

/// Bilinear resize matching TensorFlow 2's `tf.image.resize`
/// (method=bilinear, half_pixel_centers=True, antialias=False).
///
/// Output stays as float (not rounded back to 0..255 integers), exactly like
/// TF, so the values fed to the model match Colab as closely as possible.
Float32List resizeBilinearLikeTf(
  Uint8List src,
  int inW,
  int inH,
  int outW,
  int outH,
) {
  final out = Float32List(outW * outH * 3);
  final scaleX = inW / outW;
  final scaleY = inH / outH;

  // Pre-compute horizontal interpolation positions.
  final xLo = Int32List(outW);
  final xHi = Int32List(outW);
  final xLerp = Float64List(outW);
  for (var x = 0; x < outW; x++) {
    final v = (x + 0.5) * scaleX - 0.5;
    final f = v.floorToDouble();
    xLo[x] = math.max(f.toInt(), 0);
    xHi[x] = math.min(v.ceil(), inW - 1);
    xLerp[x] = v - f;
  }

  var o = 0;
  for (var y = 0; y < outH; y++) {
    final v = (y + 0.5) * scaleY - 0.5;
    final f = v.floorToDouble();
    final yLo = math.max(f.toInt(), 0);
    final yHi = math.min(v.ceil(), inH - 1);
    final yLerp = v - f;

    final rowLo = yLo * inW;
    final rowHi = yHi * inW;

    for (var x = 0; x < outW; x++) {
      final tl = (rowLo + xLo[x]) * 3;
      final tr = (rowLo + xHi[x]) * 3;
      final bl = (rowHi + xLo[x]) * 3;
      final br = (rowHi + xHi[x]) * 3;
      final xl = xLerp[x];

      for (var c = 0; c < 3; c++) {
        final top = src[tl + c] + (src[tr + c] - src[tl + c]) * xl;
        final bottom = src[bl + c] + (src[br + c] - src[bl + c]) * xl;
        out[o++] = top + (bottom - top) * yLerp;
      }
    }
  }
  return out;
}
