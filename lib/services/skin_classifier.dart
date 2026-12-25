import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'preprocess.dart';

/// Result of one prediction. Scores are softmax probabilities in the exact
/// training order: index 0 = BCC, 1 = MEL, 2 = NEV.
class Prediction {
  Prediction(this.labels, this.scores);

  final List<String> labels;
  final List<double> scores;

  int get topIndex {
    var best = 0;
    for (var i = 1; i < scores.length; i++) {
      if (scores[i] > scores[best]) best = i;
    }
    return best;
  }

  String get topLabel => labels[topIndex];
  double get topScore => scores[topIndex];
}

/// Loads combined_EfficientNetB0.tflite once and runs inference.
class SkinClassifier {
  SkinClassifier._(this._interpreter, this.labels);

  static const String modelPath =
      'assets/models/combined_EfficientNetB0.tflite';
  static const String mappingPath = 'assets/models/class_mapping.json';

  /// Class order used in training (label_map in Colab). Must never change.
  static const List<String> expectedLabels = ['BCC', 'MEL', 'NEV'];

  final Interpreter _interpreter;
  final List<String> labels;

  static Future<SkinClassifier>? _loading;

  /// Shared instance; the model is loaded only the first time.
  static Future<SkinClassifier> instance() => _loading ??= _loadOrReset();

  static Future<SkinClassifier> _loadOrReset() async {
    try {
      return await _load();
    } catch (_) {
      _loading = null; // allow a retry next time
      rethrow;
    }
  }

  static Future<SkinClassifier> _load() async {
    // 1. Read class_mapping.json and check it matches training order.
    final raw = await rootBundle.loadString(mappingPath);
    final map = jsonDecode(raw) as Map<String, dynamic>;
    final labels = List<String>.generate(
      map.length,
      (i) => map['$i'] as String,
    );
    if (!listEquals(labels, expectedLabels)) {
      throw StateError(
        'class_mapping.json order is $labels, expected $expectedLabels',
      );
    }

    // 2. Load the model and verify its real input/output details.
    final interpreter = await Interpreter.fromAsset(modelPath);
    final input = interpreter.getInputTensor(0);
    final output = interpreter.getOutputTensor(0);

    debugPrint('TFLite input : shape=${input.shape} type=${input.type}');
    debugPrint('TFLite output: shape=${output.shape} type=${output.type}');

    if (!listEquals(input.shape, [1, kInputSize, kInputSize, 3]) ||
        input.type != TensorType.float32) {
      interpreter.close();
      throw StateError(
        'Unexpected model input: ${input.shape} ${input.type}. '
        'Expected [1, 224, 224, 3] float32.',
      );
    }
    if (!listEquals(output.shape, [1, 3]) ||
        output.type != TensorType.float32) {
      interpreter.close();
      throw StateError(
        'Unexpected model output: ${output.shape} ${output.type}. '
        'Expected [1, 3] float32.',
      );
    }

    return SkinClassifier._(interpreter, labels);
  }

  /// Classifies raw image file bytes (JPEG/PNG).
  Future<Prediction> classify(Uint8List imageBytes) async {
    // Same preprocessing as Colab: RGB, bilinear resize to 224x224,
    // float32 values in 0..255 (no /255).
    final Float32List input = await preprocessInBackground(imageBytes);

    final output = [List<double>.filled(3, 0.0)];
    _interpreter.run(input.reshape([1, kInputSize, kInputSize, 3]), output);

    final scores = List<double>.from(output[0]);

    // The model ends in softmax, so scores should already sum to ~1.
    final sum = scores.fold<double>(0, (a, b) => a + b);
    debugPrint('Scores $labels = $scores (sum=${sum.toStringAsFixed(4)})');

    return Prediction(labels, scores);
  }
}
